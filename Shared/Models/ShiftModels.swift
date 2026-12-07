import Foundation

/// 班次模板：可自定义名称、上下班时间、颜色、是否休息、是否需要发报表
public struct ShiftTemplate: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var shortCode: String
    public var startHour: Int
    public var startMinute: Int
    public var endHour: Int
    public var endMinute: Int
    public var colorHex: String
    public var isRest: Bool
    /// 上「会员」及「跟诊」班次时为 true，首页提示发报表；其他上班班次为 false，首页提示录工作表
    public var requiresReport: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        shortCode: String,
        startHour: Int,
        startMinute: Int,
        endHour: Int,
        endMinute: Int,
        colorHex: String,
        isRest: Bool = false,
        requiresReport: Bool = false
    ) {
        self.id = id
        self.name = name
        self.shortCode = shortCode
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.colorHex = colorHex
        self.isRest = isRest
        self.requiresReport = requiresReport
    }

    public var timeRangeText: String {
        if isRestLike { return "全天休息" }
        return String(format: "%02d:%02d - %02d:%02d", startHour, startMinute, endHour, endMinute)
    }

    public var startTimeText: String {
        String(format: "%02d:%02d", startHour, startMinute)
    }

    public var endTimeText: String {
        String(format: "%02d:%02d", endHour, endMinute)
    }

    /// 是否按休息处理：除显式 isRest 外，对名称含「休 / 假」的班次做兜底判定，
    /// 防止自定义或导入生成的班次漏勾「休息」而导致休息日仍然响铃。
    public var isRestLike: Bool {
        if isRest { return true }
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.contains("休") || n.contains("假")
    }

    /// 上下班时间是否有效：起止时间全为 00:00 视为无效班次（多为误建），不参与任何打卡提醒
    public var hasValidWorkTime: Bool {
        !(startHour == 0 && startMinute == 0 && endHour == 0 && endMinute == 0)
    }

    /// 该班次是否应当产生上下班打卡提醒
    public var isPunchReminderEligible: Bool {
        !isRestLike && hasValidWorkTime
    }

    public func startDate(on day: Date, calendar: Calendar = .current) -> Date? {
        guard !isRestLike else { return nil }
        var comps = calendar.dateComponents([.year, .month, .day], from: day)
        comps.hour = startHour
        comps.minute = startMinute
        comps.second = 0
        return calendar.date(from: comps)
    }

    public func endDate(on day: Date, calendar: Calendar = .current) -> Date? {
        guard !isRestLike, let start = startDate(on: day, calendar: calendar) else { return nil }
        var comps = calendar.dateComponents([.year, .month, .day], from: day)
        comps.hour = endHour
        comps.minute = endMinute
        comps.second = 0
        guard var end = calendar.date(from: comps) else { return nil }
        if end <= start {
            end = calendar.date(byAdding: .day, value: 1, to: end) ?? end
        }
        return end
    }

    public static let memberID = UUID(uuidString: "11111111-1111-1111-1111-111111111101")!
    public static let clinicID = UUID(uuidString: "11111111-1111-1111-1111-111111111102")!
    public static let morningID = UUID(uuidString: "11111111-1111-1111-1111-111111111103")!
    public static let dayID = UUID(uuidString: "11111111-1111-1111-1111-111111111104")!
    public static let eveningID = UUID(uuidString: "11111111-1111-1111-1111-111111111105")!
    public static let restID = UUID(uuidString: "11111111-1111-1111-1111-111111111106")!

    public static let presetColors: [String] = [
        "#00A884", "#FF4D6D", "#0284C7", "#F97316", "#6366F1", "#10B981"
    ]

    public static let defaults: [ShiftTemplate] = [
        ShiftTemplate(
            id: memberID,
            name: "会员班",
            shortCode: "会",
            startHour: 8, startMinute: 30,
            endHour: 17, endMinute: 30,
            colorHex: "#FF4D6D",
            isRest: false,
            requiresReport: true
        ),
        ShiftTemplate(
            id: clinicID,
            name: "跟诊班",
            shortCode: "诊",
            startHour: 8, startMinute: 30,
            endHour: 17, endMinute: 30,
            colorHex: "#00A884",
            isRest: false,
            requiresReport: true
        ),
        ShiftTemplate(
            id: morningID,
            name: "早班",
            shortCode: "早",
            startHour: 8, startMinute: 0,
            endHour: 16, endMinute: 30,
            colorHex: "#0284C7",
            isRest: false,
            requiresReport: false
        ),
        ShiftTemplate(
            id: dayID,
            name: "白班",
            shortCode: "白",
            startHour: 9, startMinute: 0,
            endHour: 18, endMinute: 0,
            colorHex: "#F97316",
            isRest: false,
            requiresReport: false
        ),
        ShiftTemplate(
            id: eveningID,
            name: "晚班",
            shortCode: "晚",
            startHour: 13, startMinute: 30,
            endHour: 21, endMinute: 30,
            colorHex: "#6366F1",
            isRest: false,
            requiresReport: false
        ),
        ShiftTemplate(
            id: restID,
            name: "休息",
            shortCode: "休",
            startHour: 0, startMinute: 0,
            endHour: 0, endMinute: 0,
            colorHex: "#10B981",
            isRest: true,
            requiresReport: false
        )
    ]

    /// 参照 Kyle Desk 班次归类优先级：休息 > 精确名称 > 前缀/包含名称或简称
    public static func match(rawText: String, in templates: [ShiftTemplate]) -> (matched: ShiftTemplate?, normalizedLabel: String) {
        let trimmed = rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{3000}", with: "")
            .replacingOccurrences(of: "－", with: "-")
            .replacingOccurrences(of: "—", with: "-")
            .replacingOccurrences(of: "–", with: "-")
        let compact = trimmed.replacingOccurrences(of: " ", with: "")

        let restTemplate = templates.first(where: \.isRestLike)

        // 1. 休息类：含「休」「假」或空单元格 / 斜杠 / 横线 / 无
        if compact.isEmpty || compact.contains("休") || compact.contains("假")
            || compact == "/" || compact == "-" || compact == "--" || compact == "——" || compact == "无" {
            return (restTemplate, compact.isEmpty ? "休" : compact)
        }

        let workTemplates = templates.filter { !$0.isRestLike }

        // 2. 精确匹配班次名称或简称
        if let exact = workTemplates.first(where: { $0.name == compact || $0.shortCode == compact }) {
            return (exact, compact)
        }

        // 3. 常见简称与模糊关键词（支持如 "会员"、"跟诊"、"早1"、"正1"、"中1"、"夜" 等）
        if let containsMatch = workTemplates.first(where: {
            let core = $0.name.replacingOccurrences(of: "班", with: "")
            return compact.contains($0.name) || (!core.isEmpty && compact.contains(core)) || $0.name.contains(compact)
        }) {
            return (containsMatch, compact)
        }

        // 4. 通用医疗/门店班次简称兜底映射到默认早/白/晚
        if compact.contains("正") || compact.hasPrefix("早") {
            let fallback = workTemplates.first(where: { $0.name.contains("早") || $0.name.contains("白") })
            return (fallback, compact)
        }
        if compact.hasPrefix("中") || compact.contains("白") {
            let fallback = workTemplates.first(where: { $0.name.contains("白") })
            return (fallback, compact)
        }
        if compact == "下" || compact.contains("夜") || compact.contains("晚") {
            let fallback = workTemplates.first(where: { $0.name.contains("晚") })
            return (fallback, compact)
        }

        if let shortMatch = workTemplates.first(where: { !$0.shortCode.isEmpty && compact.hasPrefix($0.shortCode) }) {
            return (shortMatch, compact)
        }

        return (nil, compact)
    }
}

/// 统一以「周一为每周第一天，周日为最后一天」的日历工具（对齐 Kyle Desk）
public extension Calendar {
    static var mondayFirst: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2 // Monday
        calendar.locale = Locale(identifier: "zh_CN")
        return calendar
    }

    func startOfMondayWeek(for date: Date) -> Date {
        let dayStart = startOfDay(for: date)
        let weekday = component(.weekday, from: dayStart) // Sun=1, Mon=2, ..., Sat=7
        let daysFromMonday = (weekday - 2 + 7) % 7
        return self.date(byAdding: .day, value: -daysFromMonday, to: dayStart) ?? dayStart
    }

    func mondayToSundayDates(for date: Date) -> [Date] {
        let monday = startOfMondayWeek(for: date)
        return (0..<7).compactMap { self.date(byAdding: .day, value: $0, to: monday) }
    }
}

public struct Colleague: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var role: String
    public var isMe: Bool

    public init(id: UUID = UUID(), name: String, role: String, isMe: Bool = false) {
        self.id = id
        self.name = name
        self.role = role
        self.isMe = isMe
    }

    public static let meID = UUID(uuidString: "22222222-2222-2222-2222-222222222201")!
    public static let c2ID = UUID(uuidString: "22222222-2222-2222-2222-222222222202")!
    public static let c3ID = UUID(uuidString: "22222222-2222-2222-2222-222222222203")!
    public static let c4ID = UUID(uuidString: "22222222-2222-2222-2222-222222222204")!
    public static let c5ID = UUID(uuidString: "22222222-2222-2222-2222-222222222205")!
    public static let c6ID = UUID(uuidString: "22222222-2222-2222-2222-222222222206")!

    public static let defaults: [Colleague] = [
        Colleague(id: meID, name: "林林", role: "本人 · 护理", isMe: true),
        Colleague(id: c2ID, name: "苏苏", role: "护理组", isMe: false),
        Colleague(id: c3ID, name: "小雅", role: "跟诊组", isMe: false),
        Colleague(id: c4ID, name: "陈护士", role: "会员部", isMe: false),
        Colleague(id: c5ID, name: "雯雯", role: "治疗室", isMe: false),
        Colleague(id: c6ID, name: "周周", role: "导诊台", isMe: false)
    ]
}

public enum DateKeyFormatter {
    private static let formatter: DateFormatter = {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .gregorian)
        df.locale = Locale(identifier: "zh_Hans_CN")
        df.dateFormat = "yyyy-MM-dd"
        return df
    }()

    public static func key(for date: Date) -> String {
        formatter.string(from: date)
    }

    public static func date(from key: String) -> Date? {
        formatter.date(from: key)
    }
}

public enum SeedScheduleFactory {
    /// 生成以今天为基准的 30 天示范排班：今天会员班、明天跟诊班、第 4 天休息（即再上 3 天休息）
    public static func makeDefaultSchedule(from referenceDate: Date = Date()) -> [String: [UUID: UUID]] {
        let cal = Calendar.mondayFirst
        let today = cal.startOfDay(for: referenceDate)
        let myPattern: [UUID] = [
            ShiftTemplate.memberID,
            ShiftTemplate.clinicID,
            ShiftTemplate.dayID,
            ShiftTemplate.restID,
            ShiftTemplate.clinicID,
            ShiftTemplate.morningID,
            ShiftTemplate.memberID,
            ShiftTemplate.dayID,
            ShiftTemplate.restID,
            ShiftTemplate.restID
        ]
        let colleaguePatterns: [(UUID, [UUID])] = [
            (Colleague.c2ID, [ShiftTemplate.dayID, ShiftTemplate.morningID, ShiftTemplate.restID, ShiftTemplate.clinicID, ShiftTemplate.memberID]),
            (Colleague.c3ID, [ShiftTemplate.clinicID, ShiftTemplate.restID, ShiftTemplate.memberID, ShiftTemplate.dayID, ShiftTemplate.morningID]),
            (Colleague.c4ID, [ShiftTemplate.morningID, ShiftTemplate.memberID, ShiftTemplate.dayID, ShiftTemplate.clinicID, ShiftTemplate.restID]),
            (Colleague.c5ID, [ShiftTemplate.eveningID, ShiftTemplate.dayID, ShiftTemplate.restID, ShiftTemplate.morningID, ShiftTemplate.eveningID]),
            (Colleague.c6ID, [ShiftTemplate.restID, ShiftTemplate.dayID, ShiftTemplate.morningID, ShiftTemplate.memberID, ShiftTemplate.clinicID])
        ]

        var result: [String: [UUID: UUID]] = [:]
        for offset in -7...30 {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let key = DateKeyFormatter.key(for: day)
            var dayMap: [UUID: UUID] = [:]
            let idx = ((offset % myPattern.count) + myPattern.count) % myPattern.count
            dayMap[Colleague.meID] = myPattern[idx]

            for (cid, pat) in colleaguePatterns {
                let cIdx = ((offset % pat.count) + pat.count) % pat.count
                dayMap[cid] = pat[cIdx]
            }
            result[key] = dayMap
        }
        return result
    }
}
