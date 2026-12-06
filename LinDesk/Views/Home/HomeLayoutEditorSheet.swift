import SwiftUI

/// 允许用户手动拖拽调整首页模块排布顺序；「再上几天休息」永远固定最顶部不参与下移
struct HomeLayoutEditorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var draftOrder: [HomeModuleKind] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "pin.fill")
                            .foregroundStyle(LinTheme.coral)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("再上几天休息（最高优先级常驻顶部）")
                                .font(.system(size: 14, weight: .bold))
                            Text("常驻于首页最上方，方便一眼看到倒休天数。")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("顶部常驻")
                }

                Section {
                    ForEach(draftOrder) { module in
                        HStack(spacing: 12) {
                            Image(systemName: module.symbolName)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(LinTheme.mint)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(module.shortTitle)
                                    .font(.system(size: 15, weight: .semibold))
                                Text(module.subtitle)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                    .onMove { source, destination in
                        draftOrder.move(fromOffsets: source, toOffset: destination)
                    }
                } header: {
                    Text("拖动右侧把手调整顺序")
                } footer: {
                    Text("提示：上班前半小时内，「地铁到站播报」会自动临时置顶到最上方；下班时保持您当前的排布位置。")
                }

                Section {
                    Button("恢复默认排布") {
                        draftOrder = HomeModuleKind.defaultOrder
                    }
                    .foregroundStyle(LinTheme.coral)
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("调整首页布局")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("应用") {
                        appState.homeModuleOrder = draftOrder
                        appState.persist()
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                draftOrder = appState.homeModuleOrder
            }
        }
    }
}
