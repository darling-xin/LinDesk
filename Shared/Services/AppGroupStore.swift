import Foundation
import WidgetKit

/// 主 App 与 Widget / Live Activity 共享数据容器
public struct PersistedAppPayload: Codable, Sendable {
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

    public init(
        myStaffName: String = "林林",
        shifts: [ShiftTemplate] = ShiftTemplate.defaults,
        colleagues: [Colleague] = Colleague.defaults,
        schedule: [String: [UUID: UUID]] = SeedScheduleFactory.makeDefaultSchedule(),
        metroConfig: CommuteRouteConfig = CommuteRouteConfig(),
        homeModuleOrder: [HomeModuleKind] = HomeModuleKind.defaultOrder,
        completedDailyTaskKeys: Set<String> = [],
        completedPunchInKeys: Set<String> = [],
        completedPunchOutKeys: Set<String> = [],
        nurseExamConfig: NurseExamConfig = NurseExamConfig(),
        studyTasks: [StudyTask] = StudyTask.defaults,
        countdownEvents: [CountdownEvent] = CountdownEvent.makeDefaults(),
        wishItems: [WishItem] = WishItem.defaults,
        punchReminderEnabled: Bool = true,
        studyStreakDays: Int = 12
    ) {
        self.myStaffName = myStaffName
        self.shifts = shifts
        self.colleagues = colleagues
        self.schedule = schedule
        self.metroConfig = metroConfig
        self.homeModuleOrder = homeModuleOrder
        self.completedDailyTaskKeys = completedDailyTaskKeys
        self.completedPunchInKeys = completedPunchInKeys
        self.completedPunchOutKeys = completedPunchOutKeys
        self.nurseExamConfig = nurseExamConfig
        self.studyTasks = studyTasks
        self.countdownEvents = countdownEvents
        self.wishItems = wishItems
        self.punchReminderEnabled = punchReminderEnabled
        self.studyStreakDays = studyStreakDays
    }

    enum CodingKeys: String, CodingKey {
        case myStaffName, shifts, colleagues, schedule, metroConfig, homeModuleOrder
        case completedDailyTaskKeys, completedPunchInKeys, completedPunchOutKeys
        case nurseExamConfig, studyTasks, countdownEvents, wishItems
        case punchReminderEnabled, studyStreakDays
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.myStaffName = try c.decodeIfPresent(String.self, forKey: .myStaffName) ?? "林林"
        self.shifts = try c.decodeIfPresent([ShiftTemplate].self, forKey: .shifts) ?? ShiftTemplate.defaults
        self.colleagues = try c.decodeIfPresent([Colleague].self, forKey: .colleagues) ?? Colleague.defaults
        self.schedule = try c.decodeIfPresent([String: [UUID: UUID]].self, forKey: .schedule) ?? [:]
        self.metroConfig = try c.decodeIfPresent(CommuteRouteConfig.self, forKey: .metroConfig) ?? CommuteRouteConfig()
        self.homeModuleOrder = try c.decodeIfPresent([HomeModuleKind].self, forKey: .homeModuleOrder) ?? HomeModuleKind.defaultOrder
        self.completedDailyTaskKeys = try c.decodeIfPresent(Set<String>.self, forKey: .completedDailyTaskKeys) ?? []
        self.completedPunchInKeys = try c.decodeIfPresent(Set<String>.self, forKey: .completedPunchInKeys) ?? []
        self.completedPunchOutKeys = try c.decodeIfPresent(Set<String>.self, forKey: .completedPunchOutKeys) ?? []
        self.nurseExamConfig = try c.decodeIfPresent(NurseExamConfig.self, forKey: .nurseExamConfig) ?? NurseExamConfig()
        self.studyTasks = try c.decodeIfPresent([StudyTask].self, forKey: .studyTasks) ?? StudyTask.defaults
        self.countdownEvents = try c.decodeIfPresent([CountdownEvent].self, forKey: .countdownEvents) ?? CountdownEvent.makeDefaults()
        self.wishItems = try c.decodeIfPresent([WishItem].self, forKey: .wishItems) ?? WishItem.defaults
        self.punchReminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .punchReminderEnabled) ?? true
        self.studyStreakDays = try c.decodeIfPresent(Int.self, forKey: .studyStreakDays) ?? 12
    }
}

public final class AppGroupStore: @unchecked Sendable {
    public static let appGroupIdentifier = "group.com.lindesk.shared"
    public static let shared = AppGroupStore()

    private let payloadKey = "lin_desk_payload_v1"
    private let lock = NSLock()

    private var defaults: UserDefaults {
        UserDefaults(suiteName: Self.appGroupIdentifier) ?? .standard
    }

    private init() {}

    public func load() -> PersistedAppPayload {
        lock.lock()
        defer { lock.unlock() }
        guard let data = defaults.data(forKey: payloadKey),
              let decoded = try? JSONDecoder().decode(PersistedAppPayload.self, from: data) else {
            return PersistedAppPayload()
        }
        return decoded
    }

    public func save(_ payload: PersistedAppPayload) {
        lock.lock()
        if let data = try? JSONEncoder().encode(payload) {
            defaults.set(data, forKey: payloadKey)
        }
        lock.unlock()
        WidgetCenter.shared.reloadAllTimelines()
    }

    public func markPunchCompleted(dateKey: String, isClockIn: Bool) {
        var payload = load()
        if isClockIn {
            payload.completedPunchInKeys.insert(dateKey)
        } else {
            payload.completedPunchOutKeys.insert(dateKey)
        }
        save(payload)
    }

    /// 供 Widget 扩展直接读取「再上几天休息」（无排班时安全返回 hasSchedule = false）
    public func daysUntilNextRest(from referenceDate: Date = Date()) -> (days: Int, nextRestDate: Date?, todayShiftName: String, hasSchedule: Bool) {
        let payload = load()
        let cal = Calendar.mondayFirst
        let startOfToday = cal.startOfDay(for: referenceDate)
        let myID = payload.colleagues.first(where: \.isMe)?.id ?? Colleague.meID

        func shift(on date: Date) -> ShiftTemplate? {
            let key = DateKeyFormatter.key(for: date)
            guard let shiftID = payload.schedule[key]?[myID] else { return nil }
            return payload.shifts.first(where: { $0.id == shiftID })
        }

        let todayShift = shift(on: startOfToday)
        let todayName = todayShift?.name ?? "待导入"
        if todayShift?.isRestLike == true {
            return (0, startOfToday, todayName, true)
        }

        var hasAnyFutureShift = todayShift != nil
        var workingDaysCount = 0
        for offset in 0..<60 {
            guard let d = cal.date(byAdding: .day, value: offset, to: startOfToday) else { continue }
            if let s = shift(on: d) {
                hasAnyFutureShift = true
                if s.isRestLike {
                    return (workingDaysCount, d, todayName, true)
                }
                workingDaysCount += 1
            } else if offset == 0 && !hasAnyFutureShift {
                // 检查未来几天是否完全没有排班数据
                continue
            }
        }

        return (workingDaysCount, nil, todayName, hasAnyFutureShift)
    }
}
