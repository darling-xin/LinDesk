import Foundation
import UserNotifications
import ActivityKit
import SwiftUI
import CryptoKit
#if canImport(AlarmKit)
import AlarmKit
#endif

#if canImport(AlarmKit)
@available(iOS 26.0, *)
public struct PunchAlarmMetadata: AlarmMetadata {
    public init() {}
}
#endif

@MainActor
@Observable
public final class PunchReminderManager {
    /// 本 App 所有打卡提醒（通知 / 闹钟）统一使用的标识符前缀
    private static let identifierPrefix = "lin.punch."
    /// 提前提醒分钟数
    private static let leadMinutes = 5

    public private(set) var notificationAuthorized = false
    public private(set) var alarmKitAuthorized = false
    public private(set) var activeLiveActivityID: String?
    public private(set) var statusMessage: String = "准备就绪"

    public init() {}

    public func requestAllPermissions() async {
        // 1. 本地时间敏感通知权限
        let center = UNUserNotificationCenter.current()
        registerNotificationActions(center: center)
        do {
            notificationAuthorized = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            notificationAuthorized = false
        }

        // 2. iOS 26 AlarmKit 系统级全屏闹钟权限（可突破静音与专注模式）
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            let manager = AlarmManager.shared
            switch manager.authorizationState {
            case .authorized:
                alarmKitAuthorized = true
            case .notDetermined:
                do {
                    alarmKitAuthorized = try await manager.requestAuthorization() == .authorized
                } catch {
                    alarmKitAuthorized = false
                }
            default:
                alarmKitAuthorized = false
            }
        }
        #endif
    }

    /// 根据未来 7 天的排班，自动安排所有上下班前 5 分钟提醒（AlarmKit + UNUserNotificationCenter）
    ///
    /// 关键约束：
    /// 1. 每次同步前先彻底清除历史残留（本地通知 + AlarmKit 系统闹钟 + 已送达通知），避免旧排班/休息日的提醒继续响；
    /// 2. 仅当当天「我的排班」存在、且该班次为有效上班班次（非休息、上下班时间有效）时才安排提醒；
    /// 3. 提醒时间严格等于「上班 / 下班时间 - 5 分钟」，其余时间一律不提醒。
    public func syncUpcomingReminders(
        shifts: [ShiftTemplate],
        schedule: [String: [UUID: UUID]],
        myID: UUID,
        enabled: Bool
    ) async {
        // 第一步：无条件清除全部历史提醒（含旧版本遗留的、休息日的、已过期的）
        await purgeAllPunchReminders(endLiveActivities: !enabled)

        guard enabled else {
            statusMessage = "已暂停自动打卡提醒"
            return
        }

        let cal = Calendar.current
        let now = Date()
        var scheduledCount = 0

        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: now)) else { continue }
            let key = DateKeyFormatter.key(for: day)

            // 仅取「本人」当天的排班；无排班 = 不提醒
            guard let shiftID = schedule[key]?[myID],
                  let shift = shifts.first(where: { $0.id == shiftID }),
                  shift.isPunchReminderEligible else { continue }

            if let start = shift.startDate(on: day, calendar: cal),
               let fireIn = cal.date(byAdding: .minute, value: -Self.leadMinutes, to: start),
               fireIn > now {
                await scheduleSinglePunchReminder(
                    idSuffix: "\(key)-in",
                    fireDate: fireIn,
                    targetDate: start,
                    shiftName: shift.name,
                    isClockIn: true
                )
                scheduledCount += 1
            }

            if let end = shift.endDate(on: day, calendar: cal),
               let fireOut = cal.date(byAdding: .minute, value: -Self.leadMinutes, to: end),
               fireOut > now {
                await scheduleSinglePunchReminder(
                    idSuffix: "\(key)-out",
                    fireDate: fireOut,
                    targetDate: end,
                    shiftName: shift.name,
                    isClockIn: false
                )
                scheduledCount += 1
            }
        }

        statusMessage = scheduledCount > 0
            ? "已同步未来 7 天共 \(scheduledCount) 次打卡提醒"
            : "未来 7 天没有需要提醒的上班班次"
    }

    /// 彻底清除本 App 产生的所有打卡提醒：待发通知、已送达通知、AlarmKit 系统闹钟
    /// - Parameter endLiveActivities: 是否同时结束锁屏实时活动（关闭提醒时为 true，避免残留卡片）
    public func purgeAllPunchReminders(endLiveActivities: Bool = false) async {
        let center = UNUserNotificationCenter.current()

        // A. 清空所有待发与已送达的打卡通知（按前缀全量匹配，不依赖固定日期窗口）
        let pending = await center.pendingNotificationRequests()
        let pendingIDs = pending.map(\.identifier).filter { $0.hasPrefix(Self.identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: pendingIDs)

        let delivered = await center.deliveredNotifications()
        let deliveredIDs = delivered.map(\.request.identifier).filter { $0.hasPrefix(Self.identifierPrefix) }
        center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)

        // B. 清空所有由本 App 排定的 AlarmKit 系统闹钟
        // 旧实现只清理了本地通知，AlarmKit 闹钟从未被取消，导致改班 / 休息日 / 关闭开关后旧闹钟仍然响。
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            let manager = AlarmManager.shared
            let existing = (try? manager.alarms) ?? []
            for alarm in existing {
                try? manager.cancel(id: alarm.id)
            }
        }
        #endif

        // C. 关闭提醒时结束遗留的锁屏实时活动
        if endLiveActivities {
            for activity in Activity<PunchActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            activeLiveActivityID = nil
        }
    }

    private func scheduleSinglePunchReminder(
        idSuffix: String,
        fireDate: Date,
        targetDate: Date,
        shiftName: String,
        isClockIn: Bool
    ) async {
        // 二次校验：只允许在目标时间前 5 分钟这一精确时刻提醒
        let expected = targetDate.addingTimeInterval(-Double(Self.leadMinutes) * 60)
        guard abs(fireDate.timeIntervalSince(expected)) < 1 else { return }
        guard fireDate > Date() else { return }

        let timeStr = DateFormatter.localizedString(from: targetDate, dateStyle: .none, timeStyle: .short)
        let title = isClockIn ? "上班打卡提醒 · \(shiftName)" : "下班签退提醒 · \(shiftName)"
        let body = isClockIn
            ? "距离 \(timeStr) 上班只剩 5 分钟，记得打开考勤软件打卡！"
            : "距离 \(timeStr) 下班只剩 5 分钟，收拾桌面准备打卡下班吧！"

        // A. 本地时间敏感通知（支持锁屏横幅直接点「我已打卡」）
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = "LIN_PUNCH_REMINDER"
        content.userInfo = [
            "dateKey": DateKeyFormatter.key(for: targetDate),
            "isClockIn": isClockIn
        ]

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: "\(Self.identifierPrefix)\(idSuffix)", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(request)

        // B. iOS 26 AlarmKit 强提醒（系统级全屏锁屏闹钟，当今天或明天即将到来时挂载）
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *), alarmKitAuthorized, fireDate.timeIntervalSinceNow < 86400 * 2 {
            let alert = AlarmPresentation.Alert(
                title: LocalizedStringResource(stringLiteral: title),
                stopButton: AlarmButton(
                    text: "我已打卡",
                    textColor: .white,
                    systemImageName: "checkmark.circle.fill"
                )
            )
            let attributes = AlarmAttributes<PunchAlarmMetadata>(
                presentation: AlarmPresentation(alert: alert),
                metadata: PunchAlarmMetadata(),
                tintColor: Color(hex: "#FF4D6D")
            )
            let config = AlarmManager.AlarmConfiguration.alarm(
                schedule: .fixed(fireDate),
                attributes: attributes
            )
            // 使用由业务键派生的稳定 UUID，避免重复同步时产生多个同刻闹钟
            _ = try? await AlarmManager.shared.schedule(id: Self.stableAlarmID(for: idSuffix), configuration: config)
        }
        #endif
    }

    /// 由业务键派生稳定 UUID（同一 idSuffix 永远得到同一个 ID），便于幂等重排与精确取消
    private static func stableAlarmID(for idSuffix: String) -> UUID {
        let digest = SHA256.hash(data: Data("\(identifierPrefix)\(idSuffix)".utf8))
        var bytes = Array(digest.prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x50 // version 5 风格
        bytes[8] = (bytes[8] & 0x3F) | 0x80 // RFC 4122 variant
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    /// 立即在手机锁屏页面开启超大鲜艳实时活动卡片（Live Activity）+ 发送预览通知
    public func launchLockScreenLiveActivity(
        shiftName: String,
        isClockIn: Bool,
        targetDate: Date,
        dateKey: String
    ) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            statusMessage = "请在系统设置中允许 Lin desk 的实时活动权限"
            return
        }

        // 先结束旧的打卡实时活动，避免锁屏堆叠多个
        for existing in Activity<PunchActivityAttributes>.activities {
            await existing.end(nil, dismissalPolicy: .immediate)
        }

        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        let timeStr = df.string(from: targetDate)

        let attrs = PunchActivityAttributes(
            shiftName: shiftName,
            isClockIn: isClockIn,
            targetTimeText: timeStr,
            dateKey: dateKey
        )
        let state = PunchActivityAttributes.ContentState(
            targetDate: targetDate,
            isCompleted: false,
            message: isClockIn ? "即将上班，请立刻打卡" : "即将下班，记得准时签退"
        )

        do {
            let activity = try Activity.request(
                attributes: attrs,
                content: ActivityContent(state: state, staleDate: targetDate.addingTimeInterval(600)),
                pushType: nil
            )
            activeLiveActivityID = activity.id
            statusMessage = "锁屏大卡片实时活动已开启"
        } catch {
            statusMessage = "开启锁屏实时活动失败：\(error.localizedDescription)"
        }
    }

    public func endActiveLiveActivity(isClockIn: Bool) async {
        for activity in Activity<PunchActivityAttributes>.activities {
            let done = PunchActivityAttributes.ContentState(
                targetDate: Date(),
                isCompleted: true,
                message: isClockIn ? "上班打卡已完成" : "下班签退已完成"
            )
            await activity.end(ActivityContent(state: done, staleDate: nil), dismissalPolicy: .after(.now.addingTimeInterval(2)))
        }
        activeLiveActivityID = nil
    }

    public func triggerTestLockScreenAlert(shiftName: String) async {
        let targetDate = Date().addingTimeInterval(5 * 60)
        await launchLockScreenLiveActivity(
            shiftName: shiftName,
            isClockIn: true,
            targetDate: targetDate,
            dateKey: DateKeyFormatter.key(for: Date())
        )

        let content = UNMutableNotificationContent()
        content.title = "Lin desk · 上班打卡大提醒（测试）"
        content.body = "距离上班只剩 5 分钟！请立即打开考勤打卡。"
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = "LIN_PUNCH_REMINDER"
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let req = UNNotificationRequest(identifier: "\(Self.identifierPrefix)test", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(req)
    }

    private func registerNotificationActions(center: UNUserNotificationCenter) {
        let confirm = UNNotificationAction(identifier: "CONFIRM_PUNCH", title: "我已打卡", options: [.authenticationRequired])
        let snooze = UNNotificationAction(identifier: "SNOZE_2M", title: "2 分钟后再提醒", options: [])
        let category = UNNotificationCategory(
            identifier: "LIN_PUNCH_REMINDER",
            actions: [confirm, snooze],
            intentIdentifiers: []
        )
        center.setNotificationCategories([category])
    }
}
