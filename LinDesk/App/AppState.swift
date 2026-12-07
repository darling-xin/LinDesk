import Foundation
import SwiftUI
import Observation

public enum DailyTaskPrompt: Equatable {
    case report(shiftName: String)
    case worksheet(shiftName: String)
    case none
}

public struct ActivePunchPrompt: Identifiable, Equatable {
    public let id = UUID()
    public let dateKey: String
    public let shiftName: String
    public let isClockIn: Bool
    public let targetDate: Date
    public let isTestPreview: Bool
}

@MainActor
@Observable
public final class AppState {
    public var myStaffName: String
    public var shifts: [ShiftTemplate]
    public var colleagues: [Colleague]
    public var schedule: [String: [UUID: UUID]]
    public var metroConfig: CommuteRouteConfig
    public var homeModuleOrder: [HomeModuleKind]
    public var completedDailyTaskKeys: Set<String>
    public var completedPunchInKeys: Set<String>
    public var completedPunchOutKeys: Set<String>
    public var nurseExamConfig: NurseExamConfig
    public var studyTasks: [StudyTask]
    public var countdownEvents: [CountdownEvent]
    public var wishItems: [WishItem]
    public var punchReminderEnabled: Bool
    public var studyStreakDays: Int

    public var currentTime: Date = Date()
    public var simulatedHourMinute: (hour: Int, minute: Int)? = nil
    public var activePunchModal: ActivePunchPrompt? = nil
    public var snoozedUntil: Date? = nil

    public let weatherService = WeatherService()
    public let punchManager = PunchReminderManager()

    private let store = AppGroupStore.shared

    public init() {
        let payload = store.load()
        self.myStaffName = payload.myStaffName
        self.shifts = payload.shifts
        self.colleagues = payload.colleagues
        self.schedule = payload.schedule
        self.metroConfig = payload.metroConfig
        self.homeModuleOrder = payload.homeModuleOrder
        self.completedDailyTaskKeys = payload.completedDailyTaskKeys
        self.completedPunchInKeys = payload.completedPunchInKeys
        self.completedPunchOutKeys = payload.completedPunchOutKeys
        self.nurseExamConfig = payload.nurseExamConfig
        self.studyTasks = payload.studyTasks
        self.countdownEvents = payload.countdownEvents
        self.wishItems = payload.wishItems
        self.punchReminderEnabled = payload.punchReminderEnabled
        self.studyStreakDays = payload.studyStreakDays
    }

    public var effectiveNow: Date {
        guard let sim = simulatedHourMinute else { return currentTime }
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: currentTime)
        comps.hour = sim.hour
        comps.minute = sim.minute
        comps.second = 0
        return Calendar.current.date(from: comps) ?? currentTime
    }

    public var myID: UUID {
        colleagues.first(where: \.isMe)?.id ?? Colleague.meID
    }

    public var todayKey: String {
        DateKeyFormatter.key(for: effectiveNow)
    }

    public func persist() {
        let payload = PersistedAppPayload(
            myStaffName: myStaffName,
            shifts: shifts,
            colleagues: colleagues,
            schedule: schedule,
            metroConfig: metroConfig,
            homeModuleOrder: homeModuleOrder,
            completedDailyTaskKeys: completedDailyTaskKeys,
            completedPunchInKeys: completedPunchInKeys,
            completedPunchOutKeys: completedPunchOutKeys,
            nurseExamConfig: nurseExamConfig,
            studyTasks: studyTasks,
            countdownEvents: countdownEvents,
            wishItems: wishItems,
            punchReminderEnabled: punchReminderEnabled,
            studyStreakDays: studyStreakDays
        )
        store.save(payload)
    }

    public func updateMyStaffName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        myStaffName = trimmed
        if let idx = colleagues.firstIndex(where: \.isMe) {
            colleagues[idx].name = trimmed
        }
        persist()
    }

    // MARK: - 排班查询、导入与删除

    public func shift(for colleagueID: UUID, on date: Date) -> ShiftTemplate? {
        let key = DateKeyFormatter.key(for: date)
        guard let sid = schedule[key]?[colleagueID] else { return nil }
        return shifts.first(where: { $0.id == sid })
    }

    public var todayMyShift: ShiftTemplate? {
        shift(for: myID, on: effectiveNow)
    }

    public var tomorrowMyShift: ShiftTemplate? {
        guard let tmr = Calendar.current.date(byAdding: .day, value: 1, to: effectiveNow) else { return nil }
        return shift(for: myID, on: tmr)
    }

    public func setShift(_ shiftID: UUID, for colleagueID: UUID, on date: Date) {
        let key = DateKeyFormatter.key(for: date)
        var dayMap = schedule[key] ?? [:]
        dayMap[colleagueID] = shiftID
        schedule[key] = dayMap
        persist()
        syncPunchRemindersAsync()
    }

    public func updateShiftTemplate(_ updated: ShiftTemplate) {
        if let idx = shifts.firstIndex(where: { $0.id == updated.id }) {
            shifts[idx] = updated
        } else {
            shifts.append(updated)
        }
        persist()
        syncPunchRemindersAsync()
    }

    public func addColleague(name: String, role: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let person = Colleague(name: trimmed, role: role.isEmpty ? "同科室" : role, isMe: false)
        colleagues.append(person)
        var todayMap = schedule[todayKey] ?? [:]
        todayMap[person.id] = ShiftTemplate.dayID
        schedule[todayKey] = todayMap
        persist()
    }

    /// 批量写入解析后的本周排班数据（自动覆盖本周 7 天旧记录并匹配或新增人员/班次）
    public func commitImportedSchedule(drafts: [ParsedShiftDraft], weekStart: Date) {
        let cal = Calendar.mondayFirst
        let weekDates = cal.mondayToSundayDates(for: weekStart)
        let targetKeys = Set(weekDates.map { DateKeyFormatter.key(for: $0) })

        // 1. 清除该周原有排班，避免重复叠加
        for key in targetKeys {
            schedule.removeValue(forKey: key)
        }

        // 2. 逐格写入人员与班次
        for draft in drafts {
            let dKey = DateKeyFormatter.key(for: draft.date)
            let colleagueID = resolveOrCreateColleagueID(for: draft.personName)
            let shiftID = resolveOrCreateShiftID(for: draft)

            var dayMap = schedule[dKey] ?? [:]
            dayMap[colleagueID] = shiftID
            schedule[dKey] = dayMap
        }

        persist()
        syncPunchRemindersAsync()
    }

    /// 删除指定日期所在周（周一至周日）的全部排班
    public func clearWeekSchedule(containing date: Date) {
        let weekDates = Calendar.mondayFirst.mondayToSundayDates(for: date)
        for day in weekDates {
            schedule.removeValue(forKey: DateKeyFormatter.key(for: day))
        }
        persist()
        syncPunchRemindersAsync()
    }

    /// 删除全部排班数据
    public func clearAllSchedules() {
        schedule.removeAll()
        persist()
        syncPunchRemindersAsync()
    }

    private func resolveOrCreateColleagueID(for name: String) -> UUID {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned == myStaffName || cleaned.contains(myStaffName) {
            return myID
        }
        if let existing = colleagues.first(where: { $0.name == cleaned }) {
            return existing.id
        }
        let created = Colleague(name: cleaned, role: "排班导入", isMe: false)
        colleagues.append(created)
        return created.id
    }

    private func resolveOrCreateShiftID(for draft: ParsedShiftDraft) -> UUID {
        if let matched = draft.matchedShiftID, shifts.contains(where: { $0.id == matched }) {
            return matched
        }
        let label = draft.rawShiftLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if let byName = shifts.first(where: { $0.name == label || $0.shortCode == label }) {
            return byName.id
        }

        // 休息类标签（含「休 / 假」或空单元格）必须落到休息班次，绝不能注册成 8:30-17:30 的上班班次，
        // 否则休息日会被当成上班日而产生打卡提醒。
        let isRestLabel = label.isEmpty
            || label.contains("休")
            || label.contains("假")
            || label == "/" || label == "-" || label == "--" || label == "——" || label == "无"

        if isRestLabel {
            if let restShift = shifts.first(where: \.isRestLike) {
                return restShift.id
            }
            let created = ShiftTemplate(
                name: "休息",
                shortCode: "休",
                startHour: 0, startMinute: 0,
                endHour: 0, endMinute: 0,
                colorHex: "#10B981",
                isRest: true,
                requiresReport: false
            )
            shifts.append(created)
            return created.id
        }

        // 新班次名称自动注册为默认白班时段模板，方便后续继续编辑时间
        let palette = ShiftTemplate.presetColors
        let color = palette[shifts.count % palette.count]
        let created = ShiftTemplate(
            name: label,
            shortCode: String(label.prefix(1)),
            startHour: 8, startMinute: 30,
            endHour: 17, endMinute: 30,
            colorHex: color,
            isRest: false,
            requiresReport: label.contains("会员") || label.contains("跟诊")
        )
        shifts.append(created)
        return created.id
    }

    private func syncPunchRemindersAsync() {
        Task {
            await punchManager.syncUpcomingReminders(
                shifts: shifts,
                schedule: schedule,
                myID: myID,
                enabled: punchReminderEnabled
            )
        }
    }

    /// 顶部最高优先级常驻：再上几天就休息（无排班时安全返回 hasSchedule = false）
    public var restCountdownInfo: (daysRemaining: Int, nextRestDate: Date?, hasSchedule: Bool) {
        let cal = Calendar.mondayFirst
        let todayStart = cal.startOfDay(for: effectiveNow)
        if todayMyShift?.isRestLike == true {
            return (0, todayStart, true)
        }
        var hasAnyShift = todayMyShift != nil
        var workDays = 0
        for offset in 0..<60 {
            guard let d = cal.date(byAdding: .day, value: offset, to: todayStart) else { continue }
            if let s = shift(for: myID, on: d) {
                hasAnyShift = true
                if s.isRestLike {
                    return (workDays, d, true)
                }
                workDays += 1
            }
        }
        return (workDays, nil, hasAnyShift)
    }

    // MARK: - 首页每日任务提醒（会员/跟诊 -> 发报表；其他班次 -> 录工作表；勾选后当天消失）

    public var dailyTaskPrompt: DailyTaskPrompt {
        guard let s = todayMyShift, !s.isRestLike else { return .none }
        if completedDailyTaskKeys.contains(todayKey) { return .none }
        if s.requiresReport || s.name.contains("会员") || s.name.contains("跟诊") {
            return .report(shiftName: s.name)
        }
        return .worksheet(shiftName: s.name)
    }

    public func completeTodayDailyTask() {
        completedDailyTaskKeys.insert(todayKey)
        persist()
    }

    // MARK: - 地铁通勤与首页动态排序（上班前半小时置顶，下班不置顶）

    public var metroBroadcast: TrainBroadcastState {
        MetroScheduleEngine.evaluate(
            config: metroConfig,
            todayShift: todayMyShift,
            now: effectiveNow
        )
    }

    public var orderedHomeModules: [HomeModuleKind] {
        var order = homeModuleOrder
        for kind in HomeModuleKind.allCases where !order.contains(kind) {
            order.append(kind)
        }
        if metroBroadcast.shouldPinToTop {
            order.removeAll { $0 == .metroBroadcast }
            order.insert(.metroBroadcast, at: 0)
        }
        return order
    }

    // MARK: - 打卡 5 分钟前鲜艳弹窗与锁屏大卡片联动

    public func evaluatePunchWindowAndTriggerIfNeeded() {
        guard punchReminderEnabled,
              let shift = todayMyShift,
              shift.isPunchReminderEligible else { return }

        if let snooze = snoozedUntil, effectiveNow < snooze { return }

        let cal = Calendar.current
        // 严格只在上/下班前 5 分钟这一窗口内触发，其余时间一律不弹窗、不响铃
        if let start = shift.startDate(on: effectiveNow, calendar: cal),
           !completedPunchInKeys.contains(todayKey) {
            let mins = start.timeIntervalSince(effectiveNow) / 60.0
            if mins <= 5.0 && mins >= 0 && activePunchModal == nil {
                triggerPunchAlert(shiftName: shift.name, isClockIn: true, targetDate: start, isTest: false)
                return
            }
        }

        if let end = shift.endDate(on: effectiveNow, calendar: cal),
           !completedPunchOutKeys.contains(todayKey) {
            let mins = end.timeIntervalSince(effectiveNow) / 60.0
            if mins <= 5.0 && mins >= 0 && activePunchModal == nil {
                triggerPunchAlert(shiftName: shift.name, isClockIn: false, targetDate: end, isTest: false)
            }
        }
    }

    /// 手动开启 / 关闭自动打卡提醒。关闭时立即清除全部已排定提醒（含系统闹钟与锁屏卡片）。
    public func setPunchReminderEnabled(_ enabled: Bool) {
        punchReminderEnabled = enabled
        if !enabled {
            activePunchModal = nil
            snoozedUntil = nil
        }
        persist()
        syncPunchRemindersAsync()
    }

    public func triggerPunchAlert(shiftName: String, isClockIn: Bool, targetDate: Date, isTest: Bool) {
        activePunchModal = ActivePunchPrompt(
            dateKey: todayKey,
            shiftName: shiftName,
            isClockIn: isClockIn,
            targetDate: targetDate,
            isTestPreview: isTest
        )
        Task {
            await punchManager.launchLockScreenLiveActivity(
                shiftName: shiftName,
                isClockIn: isClockIn,
                targetDate: targetDate,
                dateKey: todayKey
            )
        }
    }

    public func confirmCurrentPunch(isClockIn: Bool) {
        if isClockIn {
            completedPunchInKeys.insert(todayKey)
        } else {
            completedPunchOutKeys.insert(todayKey)
        }
        activePunchModal = nil
        persist()
        Task {
            await punchManager.endActiveLiveActivity(isClockIn: isClockIn)
        }
    }

    public func snoozeCurrentPunch() {
        snoozedUntil = effectiveNow.addingTimeInterval(120)
        activePunchModal = nil
    }

    public func nextPunchTargetSummary() -> (label: String, timeText: String, isDone: Bool, isUrgent: Bool, targetDate: Date?, isClockIn: Bool) {
        guard let shift = todayMyShift, shift.isPunchReminderEligible else {
            return ("暂无排班或今日休息", "--:--", true, false, nil, true)
        }
        let cal = Calendar.current
        let start = shift.startDate(on: effectiveNow, calendar: cal)
        let end = shift.endDate(on: effectiveNow, calendar: cal)

        let inDone = completedPunchInKeys.contains(todayKey)
        let outDone = completedPunchOutKeys.contains(todayKey)

        if !inDone, let start {
            let mins = start.timeIntervalSince(effectiveNow) / 60.0
            if mins >= -30 {
                return ("上班打卡 · \(shift.name)", shift.startTimeText, false, mins <= 5, start, true)
            }
        }
        if !outDone, let end {
            let mins = end.timeIntervalSince(effectiveNow) / 60.0
            return ("下班打卡 · \(shift.name)", shift.endTimeText, false, mins <= 5 && mins >= -5, end, false)
        }
        return ("今日上下班打卡已全部完成", shift.endTimeText, true, false, end, false)
    }

    // MARK: - 护考学习任务操作

    public func toggleStudyTask(_ id: UUID) {
        guard let idx = studyTasks.firstIndex(where: { $0.id == id }) else { return }
        studyTasks[idx].isCompleted.toggle()
        persist()
    }

    public func addStudyTask(title: String, subject: StudySubject, targetHint: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        studyTasks.insert(
            StudyTask(
                title: trimmed,
                subject: subject,
                targetHint: targetHint.isEmpty ? "30 分钟" : targetHint
            ),
            at: 0
        )
        persist()
    }

    public func deleteStudyTasks(at offsets: IndexSet, in filteredIDs: [UUID]) {
        let idsToDelete = Set(offsets.map { filteredIDs[$0] })
        studyTasks.removeAll { idsToDelete.contains($0.id) }
        persist()
    }

    public func resetDailyStudyChecklist() {
        for idx in studyTasks.indices {
            studyTasks[idx].isCompleted = false
        }
        studyStreakDays += 1
        persist()
    }

    // MARK: - 倒计时与心愿清单

    public func addCountdownEvent(title: String, date: Date, category: CountdownCategory, repeatsYearly: Bool, note: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        countdownEvents.append(
            CountdownEvent(title: trimmed, targetDate: date, category: category, repeatsYearly: repeatsYearly, note: note)
        )
        persist()
    }

    public func deleteCountdownEvent(_ id: UUID) {
        countdownEvents.removeAll { $0.id == id }
        persist()
    }

    public func addWishItem(title: String, kind: WishKind, tag: String, detailMeta: String, note: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        wishItems.insert(
            WishItem(
                title: trimmed,
                kind: kind,
                tag: tag.isEmpty ? (kind == .toBuy ? "心头好" : "想去打卡") : tag,
                detailMeta: detailMeta,
                note: note
            ),
            at: 0
        )
        persist()
    }

    public func toggleWishFulfilled(_ id: UUID) {
        guard let idx = wishItems.firstIndex(where: { $0.id == id }) else { return }
        wishItems[idx].isFulfilled.toggle()
        persist()
    }

    public func deleteWishItem(_ id: UUID) {
        wishItems.removeAll { $0.id == id }
        persist()
    }

    public func lifecycleBoot() async {
        await weatherService.refreshKunmingWeather()
        await punchManager.requestAllPermissions()
        await punchManager.syncUpcomingReminders(
            shifts: shifts,
            schedule: schedule,
            myID: myID,
            enabled: punchReminderEnabled
        )
        evaluatePunchWindowAndTriggerIfNeeded()
    }
}
