import WidgetKit
import SwiftUI

struct RestCountdownEntry: TimelineEntry {
    let date: Date
    let daysRemaining: Int
    let todayShiftName: String
    let hasSchedule: Bool
}

struct RestCountdownProvider: TimelineProvider {
    func placeholder(in context: Context) -> RestCountdownEntry {
        RestCountdownEntry(date: Date(), daysRemaining: 3, todayShiftName: "会员班", hasSchedule: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (RestCountdownEntry) -> Void) {
        let info = AppGroupStore.shared.daysUntilNextRest()
        completion(RestCountdownEntry(date: Date(), daysRemaining: info.days, todayShiftName: info.todayShiftName, hasSchedule: info.hasSchedule))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RestCountdownEntry>) -> Void) {
        let info = AppGroupStore.shared.daysUntilNextRest()
        let entry = RestCountdownEntry(date: Date(), daysRemaining: info.days, todayShiftName: info.todayShiftName, hasSchedule: info.hasSchedule)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct RestCountdownWidget: Widget {
    let kind: String = "RestCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RestCountdownProvider()) { entry in
            RestCountdownWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(red: 0.96, green: 0.98, blue: 0.97)
                }
        }
        .configurationDisplayName("Lin desk 倒休小组件")
        .description("随时在桌面或锁屏一眼查看「再上几天休息」与今日班次。")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}

private struct RestCountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: RestCountdownEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            HStack(spacing: 8) {
                Image(systemName: entry.hasSchedule && entry.daysRemaining == 0 ? "leaf.fill" : "sparkles")
                    .font(.headline)
                VStack(alignment: .leading, spacing: 2) {
                    if !entry.hasSchedule {
                        Text("暂未导入排班")
                            .font(.headline.bold())
                    } else {
                        Text(entry.daysRemaining == 0 ? "今天休息！" : "再上 \(entry.daysRemaining) 天休息")
                            .font(.headline.bold())
                    }
                    Text("今日：\(entry.todayShiftName)")
                        .font(.caption)
                }
                Spacer()
            }
        default:
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Lin desk")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 0.0, green: 0.53, blue: 0.35))
                    Spacer()
                    Image(systemName: entry.hasSchedule && entry.daysRemaining == 0 ? "leaf.fill" : "sparkles")
                        .foregroundStyle(Color(red: 0.0, green: 0.66, blue: 0.52))
                }

                Spacer()

                if !entry.hasSchedule {
                    Text("待导入")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color(red: 0.06, green: 0.16, blue: 0.14))
                } else if entry.daysRemaining == 0 {
                    Text("今天休息")
                        .font(.system(size: 24, weight: .black))
                        .foregroundStyle(Color(red: 0.00, green: 0.53, blue: 0.35))
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("再上")
                            .font(.system(size: 14, weight: .bold))
                        Text("\(entry.daysRemaining)")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color(red: 0.00, green: 0.53, blue: 0.35))
                        Text("天休")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(Color(red: 0.06, green: 0.16, blue: 0.14))
                }

                Text("今日班次：\(entry.todayShiftName)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.24, green: 0.36, blue: 0.33))
            }
        }
    }
}
