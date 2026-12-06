import SwiftUI

/// 首页班次任务卡片：会员 / 跟诊班次提醒「发报表」，其他班次提醒「录工作表」，勾选后当天消失
struct ShiftActionReminderCard: View {
    let prompt: DailyTaskPrompt
    let onComplete: () -> Void

    @State private var isChecking = false

    var body: some View {
        switch prompt {
        case .none:
            EmptyView()
        case .report(let shiftName):
            cardContent(
                badge: "\(shiftName) · 专属提醒",
                title: "今天记得发送报表",
                subtitle: "上「会员 / 跟诊」班次需提交当日报表，勾选后当天自动收起。",
                buttonLabel: "已发报表",
                symbol: "paperplane.fill"
            )
        case .worksheet(let shiftName):
            cardContent(
                badge: "\(shiftName) · 每日事项",
                title: "今天记得录入工作表",
                subtitle: "常规班次别忘录入今日工作表，勾选后当天自动收起。",
                buttonLabel: "已录工作表",
                symbol: "list.clipboard.fill"
            )
        }
    }

    private func cardContent(
        badge: String,
        title: String,
        subtitle: String,
        buttonLabel: String,
        symbol: String
    ) -> some View {
        LinCard(tintColor: AppTheme.accent) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.raised)
                        .frame(width: 44, height: 44)
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(badge)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        isChecking = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            onComplete()
                        }
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: isChecking ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(isChecking ? AppTheme.positive : AppTheme.accent)
                        Text(buttonLabel)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(AppTheme.accent)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .transition(.asymmetric(insertion: .opacity, removal: .scale(scale: 0.94).combined(with: .opacity)))
    }
}
