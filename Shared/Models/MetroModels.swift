import Foundation

/// 昆明地铁线路信息
public struct MetroLine: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var shortName: String
    public var colorHex: String
    public var stations: [String]
    /// 相邻站点平均运行时间（分钟），默认约 2.8 分钟
    public var defaultHopMinutes: Double
    /// 特定区间精确运行时间（站点名称对 -> 分钟）
    public var customSegmentMinutes: [String: Int]
    public var forwardTerminal: String
    public var backwardTerminal: String
    public var firstTrainMinuteOfDay: Int
    public var lastTrainMinuteOfDay: Int
    public var branchNote: String?

    public init(
        id: String,
        name: String,
        shortName: String,
        colorHex: String,
        stations: [String],
        defaultHopMinutes: Double = 2.8,
        customSegmentMinutes: [String: Int] = [:],
        forwardTerminal: String,
        backwardTerminal: String,
        firstTrainMinuteOfDay: Int,
        lastTrainMinuteOfDay: Int,
        branchNote: String? = nil
    ) {
        self.id = id
        self.name = name
        self.shortName = shortName
        self.colorHex = colorHex
        self.stations = stations
        self.defaultHopMinutes = defaultHopMinutes
        self.customSegmentMinutes = customSegmentMinutes
        self.forwardTerminal = forwardTerminal
        self.backwardTerminal = backwardTerminal
        self.firstTrainMinuteOfDay = firstTrainMinuteOfDay
        self.lastTrainMinuteOfDay = lastTrainMinuteOfDay
        self.branchNote = branchNote
    }

    public func segmentMinutes(from a: String, to b: String) -> Int {
        if let exact = customSegmentMinutes["\(a)|\(b)"] ?? customSegmentMinutes["\(b)|\(a)"] {
            return exact
        }
        return max(2, Int(round(defaultHopMinutes)))
    }
}

public struct CommuteRouteConfig: Codable, Equatable, Sendable {
    public var lineId: String
    public var homeStation: String
    public var workStation: String
    public var walkToStationMinutes: Int
    /// 手动微调发车时刻偏移（分钟，-5 ~ +5），方便结合日常实测进站时间校准
    public var calibrationOffsetMinutes: Int
    public var showOffWorkMetro: Bool

    public init(
        lineId: String = "line1",
        homeStation: String = "驼峰街",
        workStation: String = "星耀路",
        walkToStationMinutes: Int = 5,
        calibrationOffsetMinutes: Int = 0,
        showOffWorkMetro: Bool = true
    ) {
        self.lineId = lineId
        self.homeStation = homeStation
        self.workStation = workStation
        self.walkToStationMinutes = walkToStationMinutes
        self.calibrationOffsetMinutes = calibrationOffsetMinutes
        self.showOffWorkMetro = showOffWorkMetro
    }
}

public struct TrainBroadcastState: Equatable, Sendable {
    public enum CommutePhase: String, Sendable {
        case goingToWork = "上班通勤"
        case goingHome = "下班回家"
        case standby = "常规候车"
    }

    public var line: MetroLine
    public var originStation: String
    public var destinationStation: String
    public var directionTerminal: String
    public var routeStations: [String]
    public var stopCount: Int
    public var rideMinutes: Int
    public var minutesUntilNextTrain: Int
    public var nextTrainTimeText: String
    public var followingTrainMinutes: Int
    public var followingTrainTimeText: String
    public var headwayMinutes: Int
    public var trainApproachProgress: Double
    public var isOperating: Bool
    public var phase: CommutePhase
    /// 仅上班前半小时为 true，此时自动置顶显示；下班前半小时为 false（常规位显示）
    public var shouldPinToTop: Bool
    public var shouldHighlightCard: Bool
    public var tipText: String?

    public var statusHeadline: String {
        if !isOperating {
            return "今日运营已结束 · 首班 \(line.firstTrainMinuteOfDay / 60):\(String(format: "%02d", line.firstTrainMinuteOfDay % 60))"
        }
        if minutesUntilNextTrain <= 1 {
            return "列车即将进站 · 请准备上车"
        }
        return "\(minutesUntilNextTrain) 分钟后进站"
    }
}

/// 昆明地铁真实线网基础数据（2026最新运营站点顺序）
public enum KunmingMetroData {
    public static let lines: [MetroLine] = [
        MetroLine(
            id: "line1",
            name: "1号线 / 2号线首期",
            shortName: "1号线",
            colorHex: "#E11D48",
            stations: [
                "北部汽车站", "龙头街", "司家营", "羊肠村", "霖雨桥", "北辰", "金星", "白云路",
                "火车北站", "穿心鼓楼", "交三桥", "东风广场", "塘子巷", "环城南路", "昆明火车站",
                "福德", "日新路", "巫家坝", "昌宏西路", "晓东村", "珥季路",
                "星耀路", "新亚洲体育城", "南部汽车站", "斗南", "春融街",
                "驼峰街", "联大街", "谊康南路", "大学城", "大学城南"
            ],
            defaultHopMinutes: 3.0,
            customSegmentMinutes: [
                "驼峰街|春融街": 3,
                "春融街|斗南": 5,
                "斗南|南部汽车站": 3,
                "南部汽车站|新亚洲体育城": 4,
                "新亚洲体育城|星耀路": 2,
                "星耀路|珥季路": 3,
                "珥季路|晓东村": 3,
                "晓东村|昌宏西路": 3
            ],
            forwardTerminal: "大学城南",
            backwardTerminal: "北部汽车站",
            firstTrainMinuteOfDay: 6 * 60 + 25,
            lastTrainMinuteOfDay: 22 * 60 + 57,
            branchNote: "春融街站分叉：往「驼峰街」方向请留意车头终点为「大学城南」，勿误乘昆明南火车站支线。"
        ),
        MetroLine(
            id: "line1_branch",
            name: "1号线支线（呈贡段）",
            shortName: "1号线支",
            colorHex: "#DC2626",
            stations: [
                "春融街", "市级行政中心·清风", "宜和路", "白龙潭", "昆明南火车站"
            ],
            defaultHopMinutes: 3.0,
            forwardTerminal: "昆明南火车站",
            backwardTerminal: "春融街",
            firstTrainMinuteOfDay: 6 * 60 + 20,
            lastTrainMinuteOfDay: 23 * 60 + 25,
            branchNote: "可在春融街站同台/站内换乘 1 号线主线。"
        ),
        MetroLine(
            id: "line3",
            name: "3号线",
            shortName: "3号线",
            colorHex: "#EC4899",
            stations: [
                "西山公园", "车家壁", "普坪村", "石咀", "大渔路", "西部汽车站",
                "眠山", "昌源中路", "西苑", "梁家河", "市体育馆", "潘家湾",
                "五一路", "东风广场", "拓东体育馆", "大树营", "金马寺",
                "太平村", "虹桥", "东部汽车站"
            ],
            defaultHopMinutes: 2.8,
            forwardTerminal: "东部汽车站",
            backwardTerminal: "西山公园",
            firstTrainMinuteOfDay: 6 * 60 + 20,
            lastTrainMinuteOfDay: 23 * 60 + 0
        ),
        MetroLine(
            id: "line4",
            name: "4号线",
            shortName: "4号线",
            colorHex: "#F59E0B",
            stations: [
                "金川路", "大河埂", "海屯路", "小屯", "金鼎山北路", "苏家塘",
                "小菜园", "火车北站", "白龙路", "大树营", "菊花村", "菊华",
                "和甸营", "牛街庄", "朱家村", "羊甫头", "玉缘路", "广卫",
                "塔密", "斗南", "金桂街", "梅子村", "古城", "可乐村",
                "祥丰街", "牛头山", "联大街", "吴家营", "昆明南火车站"
            ],
            defaultHopMinutes: 2.7,
            forwardTerminal: "昆明南火车站",
            backwardTerminal: "金川路",
            firstTrainMinuteOfDay: 6 * 60 + 20,
            lastTrainMinuteOfDay: 22 * 60 + 55
        ),
        MetroLine(
            id: "line5",
            name: "5号线",
            shortName: "5号线",
            colorHex: "#10B981",
            stations: [
                "世博园", "白龙寺", "石闸", "穿金路", "火车北站", "圆通山",
                "华山西路", "五一路", "弥勒寺", "严家地", "金兰路", "福海",
                "广福路西口", "大坝", "迎海路", "渔户村", "兴体路",
                "庄家塘立交桥", "金家河", "福保", "滇池国际会展中心", "宝丰"
            ],
            defaultHopMinutes: 2.6,
            forwardTerminal: "宝丰",
            backwardTerminal: "世博园",
            firstTrainMinuteOfDay: 6 * 60 + 20,
            lastTrainMinuteOfDay: 22 * 60 + 55
        ),
        MetroLine(
            id: "line6",
            name: "6号线（机场线）",
            shortName: "6号线",
            colorHex: "#06B6D4",
            stations: [
                "塘子巷", "岔街", "东郊路", "菊华", "东部汽车站",
                "大板桥", "机场前", "机场中心"
            ],
            defaultHopMinutes: 3.5,
            forwardTerminal: "机场中心",
            backwardTerminal: "塘子巷",
            firstTrainMinuteOfDay: 6 * 60 + 20,
            lastTrainMinuteOfDay: 22 * 60 + 30
        )
    ]

    public static func line(for id: String) -> MetroLine {
        lines.first(where: { $0.id == id }) ?? lines[0]
    }
}
