import SwiftUI

/// 首页打卡提醒状态卡：保持日常极简净色，仅在临近打卡 5 分钟及弹窗/锁屏大卡片时展示鲜艳高辨识警示色
struct PunchStatusCard: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        let info = appState.nextPunchTargetSummary()
        let isUrgent = info.isUrgent && !info.isDone
        let iconColor: Color = info.isDone ? AppTheme.positive : (isUrgent ? AppTheme.danger : AppTheme.accent)

        LinCard(tintColor: isUrgent ? AppTheme.danger : nil) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(isUrgent ? AppTheme.danger.opacity(0.14) : AppTheme.raised)
                            .frame(width: 42, height: 42)
                        Image(systemName: info.isDone ? "checkmark.seal.fill" : "bell.badge.waveform.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(iconColor)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(info.label)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        if info.isDone {
                            Text("当前无需操作，已保持自动监测")
                                .font(.system(size: 12))
                                .foregroundStyle(AppTheme.textSecondary)
                        } else {
                            Text("计划 \(info.timeText) · 提前 5 分钟锁屏超大卡片 + 弹窗")
                                .font(.system(size: 12))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    Spacer()

                    if !info.isDone {
                        Button("打卡") {
                            appState.confirmCurrentPunch(isClockIn: info.isClockIn)
                        }
                        .font(.system(size: 13, weight: .bold))
                        .linGlassButtonStyle(prominent: true, tint: isUrgent ? AppTheme.danger : AppTheme.accentFill)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        let shiftName = appState.todayMyShift?.name ?? "会员班"
                        appState.triggerPunchAlert(
                            shiftName: shiftName,
                            isClockIn: info.isClockIn,
                            targetDate: Date().addingTimeInterval(5 * 60),
                            isTest: true
                        )
                    } label: {
                        Label("测试鲜艳弹窗 & 锁屏大卡片", systemImage: "iphone.radiowaves.left.and.right")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .linGlassButtonStyle(prominent: false, tint: AppTheme.accent)

                    Toggle(isOn: Bindable(appState).punchReminderEnabled) {
                        Text("自动提醒")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .toggleStyle(.switch)
                    .tint(AppTheme.accentFill)
                    .fixedSize()
                    .onChange(of: appState.punchReminderEnabled) { _, newValue in
                        appState.persist()
                        Task {
                            await appState.punchManager.syncUpcomingReminders(
                                shifts: appState.shifts,
                                schedule: appState.schedule,
                                myID: appState.myID,
                                enabled: newValue
                            )
                        }
                    }
                }
            }
        }
    }
}

/// 上下班前 5 分钟鲜艳全屏弹窗提醒（保留高饱和警示对比度，确保一眼不漏）
struct PunchAlertModalView: View {
    let prompt: ActivePunchPrompt
    let onConfirm: () -> Void
    let onSnooze: () -> Void

    private var formattedTargetTime: String {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df.string(from: prompt.targetDate)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppTheme.urgentPunchStart, AppTheme.urgentPunchEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 112, height: 112)
                    Image(systemName: prompt.isClockIn ? "alarm.waves.left.and.right.fill" : "figure.walk.departure")
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 10) {
                    Text(prompt.isTestPreview ? "打卡警报预览" : "5 分钟紧急提醒")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.22), in: Capsule())

                    Text(prompt.isClockIn ? "快去上班打卡！" : "准备下班签退！")
                        .font(.system(size: 34, weight: .heavy))
                        .foregroundStyle(.white)

                    Text("\(prompt.shiftName) · 计划时间 \(formattedTargetTime)")
                        .font(.system(size: 17, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.92))
                }

                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let remain = max(0, Int(prompt.targetDate.timeIntervalSince(ctx.date)))
                    let mm = remain / 60
                    let ss = remain % 60
                    Text(String(format: "%02d:%02d", mm, ss))
                        .font(.system(size: 64, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(Color.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.45), lineWidth: 1.5)
                        }
                }

                Text("已同步开启手机锁屏超大实时活动卡片，锁屏状态下也能一眼看见。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                Spacer()

                VStack(spacing: 12) {
                    Button(action: onConfirm) {
                        Label(prompt.isClockIn ? "我已完成上班打卡" : "我已完成下班签退", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Color(hex: "#E11D48"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button(action: onSnooze) {
                        Text("2 分钟后再响一次")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }
}
