import SwiftUI

@main
struct LinDeskApp: App {
    @State private var appState = AppState()
    @State private var themeManager = ThemeManager.shared
    @State private var selectedTab: AppTab = .home

    enum AppTab: Hashable {
        case home
        case nurseExam
        case schedule
        case journal
    }

    var body: some Scene {
        WindowGroup {
            rootTabView
                .tint(AppTheme.accent)
                .preferredColorScheme(themeManager.appearance.colorScheme)
                .environment(appState)
                .task {
                    await appState.lifecycleBoot()
                }
                .task {
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(15))
                        appState.currentTime = Date()
                        appState.evaluatePunchWindowAndTriggerIfNeeded()
                    }
                }
        }
    }

    @ViewBuilder
    private var rootTabView: some View {
        let baseTabView = TabView(selection: $selectedTab) {
            Tab("首页", systemImage: "house.fill", value: .home) {
                HomeView()
            }

            Tab("护考", systemImage: "book.pages.fill", value: .nurseExam) {
                NurseExamView()
            }

            Tab("排班", systemImage: "calendar.badge.clock", value: .schedule) {
                ScheduleView()
            }

            Tab("手帐", systemImage: "sparkles.rectangle.stack.fill", value: .journal) {
                JournalView()
            }
        }

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            baseTabView
                .tabBarMinimizeBehavior(.onScrollDown)
        } else {
            baseTabView
        }
        #else
        baseTabView
        #endif
    }
}
