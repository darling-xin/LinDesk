import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState

    @State private var showLayoutEditor = false
    @State private var showMetroSettings = false
    @State private var showThemeSettings = false

    var body: some View {
        @Bindable var bindableState = appState

        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(appState.orderedHomeModules) { module in
                            moduleView(for: module)
                        }

                        scenarioQuickPreviewBar
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .refreshable {
                    await appState.weatherService.refreshKunmingWeather()
                }
            }
            // 最顶部常驻最高优先级「再上几天休息」
            .safeAreaInset(edge: .top, spacing: 0) {
                let rest = appState.restCountdownInfo
                RestCountdownBar(
                    daysRemaining: rest.daysRemaining,
                    nextRestDate: rest.nextRestDate,
                    hasSchedule: rest.hasSchedule,
                    todayShift: appState.todayMyShift
                )
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 8)
            }
            .navigationTitle("Lin desk")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if appState.simulatedHourMinute != nil {
                        Button("恢复实时") {
                            withAnimation(.spring) {
                                appState.simulatedHourMinute = nil
                            }
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                    } else {
                        Button {
                            showThemeSettings = true
                        } label: {
                            Image(systemName: "paintpalette")
                        }
                        .accessibilityLabel("外观与主题配色")
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if appState.simulatedHourMinute != nil {
                        Button {
                            showThemeSettings = true
                        } label: {
                            Image(systemName: "paintpalette")
                        }
                    }

                    Button {
                        showMetroSettings = true
                    } label: {
                        Image(systemName: "tram.fill")
                    }
                    .accessibilityLabel("地铁换站设置")

                    Button {
                        showLayoutEditor = true
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                    }
                    .accessibilityLabel("调整首页顺序")
                }
            }
            .sheet(isPresented: $showThemeSettings) {
                ThemeSettingsSheet()
            }
            .sheet(isPresented: $showLayoutEditor) {
                HomeLayoutEditorSheet()
            }
            .sheet(isPresented: $showMetroSettings) {
                MetroSettingsSheet()
            }
            .fullScreenCover(item: $bindableState.activePunchModal) { prompt in
                PunchAlertModalView(
                    prompt: prompt,
                    onConfirm: { appState.confirmCurrentPunch(isClockIn: prompt.isClockIn) },
                    onSnooze: { appState.snoozeCurrentPunch() }
                )
            }
        }
    }

    @ViewBuilder
    private func moduleView(for module: HomeModuleKind) -> some View {
        switch module {
        case .shiftTaskReminder:
            ShiftActionReminderCard(prompt: appState.dailyTaskPrompt) {
                appState.completeTodayDailyTask()
            }
        case .punchStatus:
            PunchStatusCard()
        case .metroBroadcast:
            MetroBroadcastCard(broadcast: appState.metroBroadcast) {
                showMetroSettings = true
            }
        case .weatherOverview:
            WeatherOverviewCard(
                date: appState.effectiveNow,
                todayShift: appState.todayMyShift,
                tomorrowShift: appState.tomorrowMyShift,
                weather: appState.weatherService.snapshot,
                isRefreshingWeather: appState.weatherService.isRefreshing,
                onRefreshWeather: {
                    Task {
                        await appState.weatherService.refreshKunmingWeather()
                    }
                }
            )
        }
    }

    private var scenarioQuickPreviewBar: some View {
        LinCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("时段情景自测", systemImage: "clock.arrow.2.circlepath")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    if let sim = appState.simulatedHourMinute {
                        Text(String(format: "模拟 %02d:%02d", sim.hour, sim.minute))
                            .font(.system(size: 12, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.accent)
                    } else {
                        Text("当前实时")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        scenarioChip("实时时间", hour: nil, min: nil)
                        scenarioChip("上班前25分(地铁置顶)", hour: 8, min: 5)
                        scenarioChip("上班前4分(打卡弹窗)", hour: 8, min: 26)
                        scenarioChip("下班前25分(不置顶)", hour: 17, min: 5)
                        scenarioChip("下班前4分(签退弹窗)", hour: 17, min: 26)
                    }
                }
            }
        }
    }

    private func scenarioChip(_ title: String, hour: Int?, min: Int?) -> some View {
        let isActive: Bool = {
            if let hour, let min, let sim = appState.simulatedHourMinute {
                return sim.hour == hour && sim.minute == min
            }
            return hour == nil && appState.simulatedHourMinute == nil
        }()

        return Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                if let hour, let min {
                    appState.simulatedHourMinute = (hour, min)
                    appState.evaluatePunchWindowAndTriggerIfNeeded()
                } else {
                    appState.simulatedHourMinute = nil
                }
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isActive ? AppTheme.onAccent : AppTheme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    isActive ? AppTheme.accentFill : AppTheme.raised,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }
}
