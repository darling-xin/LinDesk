import SwiftUI

struct WishlistSection: View {
    @Environment(AppState.self) private var appState

    @State private var filterKind: WishKind? = nil
    @State private var showAddWishSheet = false

    private var filteredWishes: [WishItem] {
        guard let filterKind else { return appState.wishItems }
        return appState.wishItems.filter { $0.kind == filterKind }
    }

    private var buyCount: Int {
        appState.wishItems.filter { $0.kind == .toBuy && !$0.isFulfilled }.count
    }

    private var visitCount: Int {
        appState.wishItems.filter { $0.kind == .toVisit && !$0.isFulfilled }.count
    }

    var body: some View {
        VStack(spacing: 16) {
            summaryAndFilterCard
            wishesList
        }
        .sheet(isPresented: $showAddWishSheet) {
            AddWishItemSheet()
        }
    }

    private var summaryAndFilterCard: some View {
        LinCard {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    miniCounter(title: "想买好物", count: buyCount, symbol: "bag.fill")
                    miniCounter(title: "想去想玩", count: visitCount, symbol: "map.fill")
                }

                HStack(spacing: 8) {
                    wishFilterButton(title: "全部心愿", kind: nil)
                    wishFilterButton(title: "想买的东西", kind: .toBuy)
                    wishFilterButton(title: "想去想玩", kind: .toVisit)

                    Spacer()

                    Button {
                        showAddWishSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .linGlassButtonStyle(prominent: true)
                }
            }
        }
    }

    private func miniCounter(title: String, count: Int, symbol: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
                .frame(width: 34, height: 34)
                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                Text("\(count) 个待实现")
                    .font(.system(size: 14, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Spacer()
        }
        .padding(10)
        .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func wishFilterButton(title: String, kind: WishKind?) -> some View {
        let active = filterKind == kind
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                filterKind = kind
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(active ? AppTheme.onAccent : AppTheme.textSecondary)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(active ? AppTheme.accentFill : AppTheme.raised, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var wishesList: some View {
        VStack(spacing: 10) {
            ForEach(filteredWishes) { item in
                LinCard {
                    HStack(spacing: 12) {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                                appState.toggleWishFulfilled(item.id)
                            }
                        } label: {
                            Image(systemName: item.isFulfilled ? "heart.circle.fill" : "circle")
                                .font(.system(size: 23, weight: .semibold))
                                .foregroundStyle(item.isFulfilled ? AppTheme.positive : AppTheme.accent)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(item.title)
                                    .font(.system(size: 15, weight: .bold))
                                    .strikethrough(item.isFulfilled, color: AppTheme.textMuted)
                                    .foregroundStyle(item.isFulfilled ? AppTheme.textMuted : AppTheme.textPrimary)

                                Text(item.tag)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(AppTheme.raised, in: Capsule())
                            }

                            if !item.detailMeta.isEmpty || !item.note.isEmpty {
                                Text([item.detailMeta, item.note].filter { !$0.isEmpty }.joined(separator: " · "))
                                    .font(.system(size: 12))
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }

                        Spacer()

                        Button {
                            withAnimation {
                                appState.deleteWishItem(item.id)
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.textMuted)
                                .padding(4)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

private struct AddWishItemSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var kind: WishKind = .toBuy
    @State private var title = ""
    @State private var tag = ""
    @State private var detailMeta = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("心愿类型") {
                    Picker("分类", selection: $kind) {
                        ForEach(WishKind.allCases) { k in
                            Label(k.rawValue, systemImage: k.symbolName).tag(k)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("内容记录") {
                    TextField(kind == .toBuy ? "想买什么？（如：宝丽来相机）" : "想去哪里？（如：大理喜洲稻田）", text: $title)
                    TextField(kind == .toBuy ? "标签（如：数码 / 穿搭 / 美妆）" : "标签（如：昆明周边 / 旅行）", text: $tag)
                    TextField(kind == .toBuy ? "预算或品牌（如：预算 ¥399）" : "地点城市（如：昆明 · 西山）", text: $detailMeta)
                    TextField("小愿望备注（可选）", text: $note)
                }
            }
            .navigationTitle("写下新心愿")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        appState.addWishItem(title: title, kind: kind, tag: tag, detailMeta: detailMeta, note: note)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.bold)
                }
            }
        }
    }
}
