import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents

/// 锁屏页面超大鲜艳实时打卡卡片 & 灵动岛视图
struct PunchLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PunchActivityAttributes.self) { context in
            LockScreenPunchBannerView(context: context)
                .activityBackgroundTint(
                    context.state.isCompleted
                        ? Color(red: 0.06, green: 0.65, blue: 0.45)
                        : (context.attributes.isClockIn
                            ? Color(red: 0.96, green: 0.22, blue: 0.36)
                            : Color(red: 0.96, green: 0.45, blue: 0.09))
                )
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: context.attributes.isClockIn ? "alarm.waves.left.and.right.fill" : "figure.walk.departure")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        Text(context.attributes.shiftName)
                            .font(.caption.bold())
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if !context.state.isCompleted {
                        Text(timerInterval: Date.now...max(Date.now.addingTimeInterval(1), context.state.targetDate), countsDown: true)
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(.yellow)
                            .multilineTextAlignment(.trailing)
                    } else {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 12) {
                        Text(context.attributes.isClockIn ? "上班打卡还剩" : "下班签退还剩")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                        Spacer()
                        if !context.state.isCompleted {
                            Button(intent: ConfirmPunchIntent(
                                dateKey: context.attributes.dateKey,
                                isClockIn: context.attributes.isClockIn
                            )) {
                                Label("我已打卡", systemImage: "checkmark.circle.fill")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Color(red: 0.9, green: 0.15, blue: 0.32))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                    .background(Color.white, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: context.state.isCompleted ? "checkmark.circle.fill" : "bell.badge.fill")
                    .foregroundStyle(context.state.isCompleted ? .green : Color(red: 1.0, green: 0.32, blue: 0.44))
            } compactTrailing: {
                if context.state.isCompleted {
                    Text("已打")
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                } else {
                    Text(timerInterval: Date.now...max(Date.now.addingTimeInterval(1), context.state.targetDate), countsDown: true)
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.5))
                        .frame(width: 46)
                }
            } minimal: {
                Image(systemName: "alarm.fill")
                    .foregroundStyle(Color(red: 1.0, green: 0.32, blue: 0.44))
            }
        }
    }
}

/// 专门为锁屏页面放大设计的鲜艳高对比度卡片：包含超大号倒计时、班次标题及直接可点的「我已打卡」按钮
private struct LockScreenPunchBannerView: View {
    let context: ActivityViewContext<PunchActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.24))
                        .frame(width: 42, height: 42)
                    Image(systemName: context.state.isCompleted ? "checkmark.seal.fill" : "alarm.waves.left.and.right.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("LIN DESK · 紧急打卡提醒")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.88))
                    Text(context.attributes.isClockIn ? "上班打卡 · \(context.attributes.shiftName)" : "下班签退 · \(context.attributes.shiftName)")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(.white)
                }

                Spacer()

                Text(context.attributes.targetTimeText)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color(red: 0.9, green: 0.14, blue: 0.32))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white, in: Capsule())
            }

            if context.state.isCompleted {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.white)
                    Text(context.state.message)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(.vertical, 8)
            } else {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("距离打卡仅剩")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white.opacity(0.86))
                        Text(timerInterval: Date.now...max(Date.now.addingTimeInterval(1), context.state.targetDate), countsDown: true)
                            .font(.system(size: 38, weight: .black, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }

                    Spacer()

                    Button(intent: ConfirmPunchIntent(
                        dateKey: context.attributes.dateKey,
                        isClockIn: context.attributes.isClockIn
                    )) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18, weight: .bold))
                            Text("我已打卡")
                                .font(.system(size: 16, weight: .heavy))
                        }
                        .foregroundStyle(Color(red: 0.88, green: 0.12, blue: 0.30))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
    }
}
