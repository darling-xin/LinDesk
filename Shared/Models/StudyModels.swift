import Foundation

public struct NurseExamConfig: Codable, Equatable, Sendable {
    public var examTitle: String
    public var examDate: Date
    public var prepStartDate: Date

    public init(
        examTitle: String = "2027年护士执业资格考试",
        examDate: Date = NurseExamConfig.defaultExamDate(),
        prepStartDate: Date = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    ) {
        self.examTitle = examTitle
        self.examDate = examDate
        self.prepStartDate = prepStartDate
    }

    public static func defaultExamDate() -> Date {
        var comps = DateComponents()
        comps.year = 2027
        comps.month = 4
        comps.day = 24
        comps.hour = 9
        return Calendar.current.date(from: comps) ?? Date().addingTimeInterval(86400 * 140)
    }

    public func daysRemaining(from now: Date = Date()) -> Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        let end = cal.startOfDay(for: examDate)
        return max(0, cal.dateComponents([.day], from: start, to: end).day ?? 0)
    }

    public func progressRatio(from now: Date = Date()) -> Double {
        let total = max(1, examDate.timeIntervalSince(prepStartDate))
        let elapsed = now.timeIntervalSince(prepStartDate)
        return min(1.0, max(0.05, elapsed / total))
    }
}

public enum StudySubject: String, Codable, CaseIterable, Identifiable, Sendable {
    case professionalPractice = "专业实务"
    case practicalAbility = "实践能力"
    case wrongQuestions = "错题复盘"
    case mockExam = "真题模考"

    public var id: String { rawValue }

    public var colorHex: String {
        switch self {
        case .professionalPractice: return "#0284C7"
        case .practicalAbility: return "#00A884"
        case .wrongQuestions: return "#FF4D6D"
        case .mockExam: return "#F97316"
        }
    }

    public var symbolName: String {
        switch self {
        case .professionalPractice: return "stethoscope"
        case .practicalAbility: return "cross.case.fill"
        case .wrongQuestions: return "arrow.uturn.backward.circle.fill"
        case .mockExam: return "doc.text.magnifyingglass"
        }
    }
}

public struct StudyTask: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var subject: StudySubject
    public var targetHint: String
    public var isCompleted: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        subject: StudySubject,
        targetHint: String,
        isCompleted: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.subject = subject
        self.targetHint = targetHint
        self.isCompleted = isCompleted
        self.createdAt = createdAt
    }

    public static let defaults: [StudyTask] = [
        StudyTask(title: "循环系统常见病护理精练", subject: .professionalPractice, targetHint: "50 题"),
        StudyTask(title: "静脉输液与急救操作要点背诵", subject: .practicalAbility, targetHint: "30 分钟"),
        StudyTask(title: "消化系统高频错题二刷整理", subject: .wrongQuestions, targetHint: "20 题"),
        StudyTask(title: "2025 护考真题卷（一）限时训练", subject: .mockExam, targetHint: "45 分钟")
    ]
}
