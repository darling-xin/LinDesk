import Foundation

public enum CountdownCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case birthday = "生日"
    case anniversary = "纪念日"
    case travel = "出行"
    case exam = "考试"
    case other = "其他"

    public var id: String { rawValue }

    public var colorHex: String {
        switch self {
        case .birthday: return "#FF4D6D"
        case .anniversary: return "#F97316"
        case .travel: return "#00A884"
        case .exam: return "#0284C7"
        case .other: return "#6366F1"
        }
    }

    public var symbolName: String {
        switch self {
        case .birthday: return "birthday.cake.fill"
        case .anniversary: return "heart.fill"
        case .travel: return "airplane"
        case .exam: return "graduationcap.fill"
        case .other: return "sparkles"
        }
    }
}

public struct CountdownEvent: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var targetDate: Date
    public var category: CountdownCategory
    public var repeatsYearly: Bool
    public var note: String

    public init(
        id: UUID = UUID(),
        title: String,
        targetDate: Date,
        category: CountdownCategory,
        repeatsYearly: Bool = false,
        note: String = ""
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.category = category
        self.repeatsYearly = repeatsYearly
        self.note = note
    }

    public func nextOccurrence(from now: Date = Date()) -> Date {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        let baseStart = cal.startOfDay(for: targetDate)
        guard repeatsYearly else { return baseStart }

        let comps = cal.dateComponents([.month, .day], from: baseStart)
        var currentYearComps = cal.dateComponents([.year], from: todayStart)
        currentYearComps.month = comps.month
        currentYearComps.day = comps.day
        guard var candidate = cal.date(from: currentYearComps) else { return baseStart }
        if candidate < todayStart {
            currentYearComps.year = (currentYearComps.year ?? 2026) + 1
            candidate = cal.date(from: currentYearComps) ?? candidate
        }
        return candidate
    }

    public func daysRemaining(from now: Date = Date()) -> Int {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)
        let target = nextOccurrence(from: now)
        return cal.dateComponents([.day], from: todayStart, to: target).day ?? 0
    }

    public static func makeDefaults(referenceDate: Date = Date()) -> [CountdownEvent] {
        let cal = Calendar.current
        let bday = cal.date(byAdding: .day, value: 22, to: referenceDate) ?? referenceDate
        let anniv = cal.date(byAdding: .day, value: 45, to: referenceDate) ?? referenceDate
        let trip = cal.date(byAdding: .day, value: 14, to: referenceDate) ?? referenceDate
        return [
            CountdownEvent(title: "我的生日", targetDate: bday, category: .birthday, repeatsYearly: true, note: "提前订草莓奶油小蛋糕"),
            CountdownEvent(title: "滇池南岸周末小旅行", targetDate: trip, category: .travel, repeatsYearly: false, note: "海晏村看落日与拍照"),
            CountdownEvent(title: "在一起纪念日", targetDate: anniv, category: .anniversary, repeatsYearly: true, note: "一起吃云南野生菌火锅")
        ]
    }
}

public enum WishKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case toBuy = "想买的东西"
    case toVisit = "想去想玩的地方"

    public var id: String { rawValue }

    public var symbolName: String {
        switch self {
        case .toBuy: return "bag.fill"
        case .toVisit: return "map.fill"
        }
    }

    public var accentHex: String {
        switch self {
        case .toBuy: return "#FF4D6D"
        case .toVisit: return "#00A884"
        }
    }
}

public struct WishItem: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var kind: WishKind
    public var tag: String
    public var detailMeta: String
    public var note: String
    public var isFulfilled: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        kind: WishKind,
        tag: String,
        detailMeta: String,
        note: String = "",
        isFulfilled: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.tag = tag
        self.detailMeta = detailMeta
        self.note = note
        self.isFulfilled = isFulfilled
        self.createdAt = createdAt
    }

    public static let defaults: [WishItem] = [
        WishItem(title: "奶白色降噪头戴耳机", kind: .toBuy, tag: "学习好物", detailMeta: "预算 ¥1,299", note: "背护考刷题时戴着超专注"),
        WishItem(title: "富士拍立得 Mini 12 薄荷绿", kind: .toBuy, tag: "手帐搭子", detailMeta: "预算 ¥580", note: "记录每次出去玩的照片"),
        WishItem(title: "法式薄荷绿通勤开衫", kind: .toBuy, tag: "春城穿搭", detailMeta: "预算 ¥260", note: "昆明早晚温差大刚好披"),
        WishItem(title: "大理沙溪古镇慢住两晚", kind: .toVisit, tag: "云南短途", detailMeta: "大理 · 剑川", note: "玉津桥早晨散步、喝手冲咖啡"),
        WishItem(title: "斗南花市夜场挑鲜切花", kind: .toVisit, tag: "昆明周边", detailMeta: "1号线直达斗南站", note: "下班顺路就能买一大束洋桔梗"),
        WishItem(title: "抚仙湖太阳山环湖日落", kind: .toVisit, tag: "周末兜风", detailMeta: "玉溪 · 澄江", note: "挑个晴天去吹海风")
    ]
}

/// 首页可手动调整顺序的模块（注意：「再上几天休息」常驻在最顶部不参与排序；「地铁播报」上班前半小时自动临时置顶）
public enum HomeModuleKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case shiftTaskReminder = "今日班次任务（发报表 / 录工作表）"
    case punchStatus = "上下班打卡提醒"
    case metroBroadcast = "昆明地铁通勤播报"
    case weatherOverview = "日期、天气与穿衣推荐"

    public var id: String { rawValue }

    public var shortTitle: String {
        switch self {
        case .shiftTaskReminder: return "工作报表提醒"
        case .punchStatus: return "打卡警报状态"
        case .metroBroadcast: return "地铁到站播报"
        case .weatherOverview: return "天气穿衣与概览"
        }
    }

    public var subtitle: String {
        switch self {
        case .shiftTaskReminder: return "会员/跟诊发报表 · 其他班录工作表"
        case .punchStatus: return "上班/下班前5分钟鲜艳弹窗与锁屏大提醒"
        case .metroBroadcast: return "上班前半小时自动临时置顶显示"
        case .weatherOverview: return "昆明天气、温差穿衣与明日班次"
        }
    }

    public var symbolName: String {
        switch self {
        case .shiftTaskReminder: return "checkmark.seal.fill"
        case .punchStatus: return "bell.badge.fill"
        case .metroBroadcast: return "tram.fill"
        case .weatherOverview: return "sun.max.fill"
        }
    }

    public static let defaultOrder: [HomeModuleKind] = [
        .shiftTaskReminder,
        .punchStatus,
        .metroBroadcast,
        .weatherOverview
    ]
}
