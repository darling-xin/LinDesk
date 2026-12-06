import Foundation
import ActivityKit
import AppIntents

/// 锁屏实时活动属性：用于上班前/下班前5分钟在锁屏界面展示超大鲜艳打卡提醒卡片
public struct PunchActivityAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var targetDate: Date
        public var isCompleted: Bool
        public var message: String

        public init(targetDate: Date, isCompleted: Bool = false, message: String) {
            self.targetDate = targetDate
            self.isCompleted = isCompleted
            self.message = message
        }
    }

    public var shiftName: String
    public var isClockIn: Bool
    public var targetTimeText: String
    public var dateKey: String

    public init(shiftName: String, isClockIn: Bool, targetTimeText: String, dateKey: String) {
        self.shiftName = shiftName
        self.isClockIn = isClockIn
        self.targetTimeText = targetTimeText
        self.dateKey = dateKey
    }
}

/// 在锁屏卡片 / 灵动岛上直接点击「我已打卡」触发的 AppIntent
public struct ConfirmPunchIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "确认完成打卡"
    public static let description = IntentDescription("在锁屏直接标记今日上班或下班打卡已完成")

    @Parameter(title: "日期键值")
    public var dateKey: String

    @Parameter(title: "是否上班打卡")
    public var isClockIn: Bool

    public init() {
        self.dateKey = DateKeyFormatter.key(for: Date())
        self.isClockIn = true
    }

    public init(dateKey: String, isClockIn: Bool) {
        self.dateKey = dateKey
        self.isClockIn = isClockIn
    }

    public func perform() async throws -> some IntentResult {
        AppGroupStore.shared.markPunchCompleted(dateKey: dateKey, isClockIn: isClockIn)
        for activity in Activity<PunchActivityAttributes>.activities {
            if activity.attributes.dateKey == dateKey && activity.attributes.isClockIn == isClockIn {
                let doneState = PunchActivityAttributes.ContentState(
                    targetDate: Date(),
                    isCompleted: true,
                    message: isClockIn ? "上班打卡已完成" : "下班签退已完成"
                )
                await activity.update(ActivityContent(state: doneState, staleDate: nil))
                await activity.end(ActivityContent(state: doneState, staleDate: nil), dismissalPolicy: .after(.now.addingTimeInterval(4)))
            }
        }
        return .result()
    }
}
