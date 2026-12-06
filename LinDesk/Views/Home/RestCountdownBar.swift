import SwiftUI

/// 首页最顶部常驻胶囊，优先级最高：显示「再上几天休息」
struct RestCountdownBar: View {
    let daysRemaining: Int
    let nextRestDate: Date?
    let hasSchedule: Bool
    let todayShift: ShiftTemplate?

    private var weekdayLabel: String {
        if !hasSchedule { return "点击「排班」导入或添加本周班表" }
        guard let nextRestDate else { return "暂无未来休息日记录" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hans_CN")
        df.dateFormat = "M月d日 EEEE"
        return "下次休息：\(df.string(from: nextRestDate))"
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.raised)
                    .frame(width: 38, height: 38)
                Image(systemName: hasSchedule && daysRemaining == 0 ? "leaf.fill" : "sparkles")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
            }

            VStack(alignment: .leading, spacing: 2) {
                if !hasSchedule {
                    Text("暂未导入排班")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                } else if daysRemaining == 0 {
                    Text("今天休息 · 尽情充电")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("再上")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(daysRemaining)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.accent)
                        Text("天就休息")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
                Text(weekdayLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer(minLength: 8)

            if hasSchedule && daysRemaining > 0 {
                HStack(spacing: 4) {
                    ForEach(0..<min(daysRemaining, 6), id: \.self) { idx in
                        Capsule()
                            .fill(idx == 0 ? AppTheme.accentFill : AppTheme.accent.opacity(0.28))
                            .frame(width: idx == 0 ? 12 : 6, height: 6)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppTheme.card.opacity(0.85), in: Capsule())
            } else if let todayShift, hasSchedule {
                Text(todayShift.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.raised, in: Capsule())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .linLiquidGlass(
            tint: AppTheme.accent.opacity(0.08),
            interactive: false,
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }
}
