import Foundation
import UserNotifications
import ActivityKit
import SwiftUI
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
    public func syncUpcomingReminders(
        shifts: [ShiftTemplate],
        schedule: [String: [UUID: UUID]],
        myID: UUID,
        enabled: Bool
    ) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: upcomingNotificationIdentifiers())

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
            guard let shiftID = schedule[key]?[myID],
                  let shift = shifts.first(where: { $0.id == shiftID }),
                  !shift.isRest else { continue }

            if let start = shift.startDate(on: day, calendar: cal),
               let fireIn = cal.date(byAdding: .minute, value: -5, to: start),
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
               let fireOut = cal.date(byAdding: .minute, value: -5, to: end),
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

        statusMessage = "已同步未来 7 天共 \(scheduledCount) 次打卡警报"
    }

    private func scheduleSinglePunchReminder(
        idSuffix: String,
        fireDate: Date,
        targetDate: Date,
        shiftName: String,
        isClockIn: Bool
    ) async {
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
        let request = UNNotificationRequest(identifier: "lin.punch.\(idSuffix)", content: content, trigger: trigger)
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
            _ = try? await AlarmManager.shared.schedule(id: UUID(), configuration: config)
        }
        #endif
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
        let req = UNNotificationRequest(identifier: "lin.punch.test", content: content, trigger: trigger)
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

    private func upcomingNotificationIdentifiers() -> [String] {
        var ids: [String] = []
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        for offset in -1..<8 {
            if let d = cal.date(byAdding: .day, value: offset, to: today) {
                let k = DateKeyFormatter.key(for: d)
                ids.append("lin.punch.\(k)-in")
                ids.append("lin.punch.\(k)-out")
            }
        }
        return ids
    }
}
