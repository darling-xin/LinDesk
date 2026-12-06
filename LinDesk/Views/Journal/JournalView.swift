import SwiftUI

/// 第四页「手帐」：单主题色液态玻璃分段切换「日历倒计时」与「心愿清单」
struct JournalView: View {
    enum Segment: String, CaseIterable, Identifiable {
        case calendar = "日历倒计时"
        case wishlist = "心愿清单"

        var id: String { rawValue }
    }

    @State private var selectedSegment: Segment = .calendar

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        liquidSegmentSwitcher

                        if selectedSegment == .calendar {
                            CalendarCountdownSection()
                                .transition(.opacity)
                        } else {
                            WishlistSection()
                                .transition(.opacity)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("我的手帐")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var liquidSegmentSwitcher: some View {
        LinGlassContainer(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(Segment.allCases) { segment in
                    let isSelected = selectedSegment == segment
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            selectedSegment = segment
                        }
                    } label: {
                        Label(
                            segment.rawValue,
                            systemImage: segment == .calendar ? "calendar" : "heart.text.square.fill"
                        )
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(isSelected ? AppTheme.onAccent : AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            if isSelected {
                                Capsule().fill(AppTheme.accentFill)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(5)
            .linLiquidGlass(tint: AppTheme.accent.opacity(0.06), interactive: true, in: Capsule())
        }
    }
}
