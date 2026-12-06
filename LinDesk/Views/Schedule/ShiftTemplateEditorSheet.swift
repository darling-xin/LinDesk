import SwiftUI

struct ShiftTemplateEditorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var editingShift: ShiftTemplate? = nil
    @State private var showNewColleagueAlert = false
    @State private var newColleagueName = ""
    @State private var newColleagueRole = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(appState.shifts) { shift in
                        Button {
                            editingShift = shift
                        } label: {
                            HStack(spacing: 12) {
                                Text(shift.shortCode)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 34, height: 34)
                                    .background(Color(hex: shift.colorHex), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(shift.name)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(LinTheme.inkPrimary)
                                        if shift.requiresReport {
                                            Text("需发报表")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(LinTheme.coral)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(LinTheme.coral.opacity(0.12), in: Capsule())
                                        }
                                    }
                                    Text(shift.timeRangeText)
                                        .font(.system(size: 13, weight: .medium))
                                        .monospacedDigit()
                                        .foregroundStyle(LinTheme.inkSecondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(LinTheme.inkMuted)
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    Button {
                        editingShift = ShiftTemplate(
                            name: "新班次",
                            shortCode: "班",
                            startHour: 8, startMinute: 30,
                            endHour: 17, endMinute: 30,
                            colorHex: "#00A884",
                            isRest: false,
                            requiresReport: false
                        )
                    } label: {
                        Label("新增自定义班次", systemImage: "plus.circle.fill")
                            .foregroundStyle(LinTheme.mint)
                    }
                } header: {
                    Text("班次及上下班时间")
                } footer: {
                    Text("修改任意班次的上下班时间后，首页的地铁置顶时段和前 5 分钟打卡警报会自动同步更新。")
                }

                Section {
                    ForEach(appState.colleagues) { person in
                        HStack {
                            Text(person.name)
                                .font(.system(size: 15, weight: person.isMe ? .bold : .medium))
                            if person.isMe {
                                Text("本人")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(LinTheme.coral)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(LinTheme.coral.opacity(0.12), in: Capsule())
                            }
                            Spacer()
                            Text(person.role)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in
                        let deletable = offsets.filter { !appState.colleagues[$0].isMe }
                        appState.colleagues.remove(atOffsets: IndexSet(deletable))
                        appState.persist()
                    }

                    Button {
                        newColleagueName = ""
                        newColleagueRole = ""
                        showNewColleagueAlert = true
                    } label: {
                        Label("添加同事", systemImage: "person.badge.plus")
                            .foregroundStyle(LinTheme.sky)
                    }
                } header: {
                    Text("排班人员列表")
                }
            }
            .navigationTitle("班次与时间设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .sheet(item: $editingShift) { shift in
                SingleShiftFormView(shift: shift) { updated in
                    appState.updateShiftTemplate(updated)
                }
            }
            .alert("添加同科室同事", isPresented: $showNewColleagueAlert) {
                TextField("姓名（如：小敏）", text: $newColleagueName)
                TextField("岗位分组（如：治疗室）", text: $newColleagueRole)
                Button("取消", role: .cancel) {}
                Button("添加") {
                    appState.addColleague(name: newColleagueName, role: newColleagueRole)
                }
            }
        }
    }
}

private struct SingleShiftFormView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var shortCode: String
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var colorHex: String
    @State private var isRest: Bool
    @State private var requiresReport: Bool

    private let originalID: UUID
    private let onSave: (ShiftTemplate) -> Void

    private let palette = ["#FF4D6D", "#00A884", "#0284C7", "#F97316", "#6366F1", "#10B981", "#EC4899"]

    init(shift: ShiftTemplate, onSave: @escaping (ShiftTemplate) -> Void) {
        self.originalID = shift.id
        self.onSave = onSave
        _name = State(initialValue: shift.name)
        _shortCode = State(initialValue: shift.shortCode)
        _colorHex = State(initialValue: shift.colorHex)
        _isRest = State(initialValue: shift.isRest)
        _requiresReport = State(initialValue: shift.requiresReport)

        let cal = Calendar.current
        var sComps = cal.dateComponents([.year, .month, .day], from: Date())
        sComps.hour = shift.startHour
        sComps.minute = shift.startMinute
        var eComps = sComps
        eComps.hour = shift.endHour
        eComps.minute = shift.endMinute

        _startTime = State(initialValue: cal.date(from: sComps) ?? Date())
        _endTime = State(initialValue: cal.date(from: eComps) ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本名称") {
                    TextField("班次名称（如：会员班）", text: $name)
                    TextField("简称单字（如：会）", text: $shortCode)
                }

                Section("时间与类型") {
                    Toggle("设为休息日（不计入上班与打卡）", isOn: $isRest)
                    if !isRest {
                        DatePicker("上班时间", selection: $startTime, displayedComponents: .hourAndMinute)
                        DatePicker("下班时间", selection: $endTime, displayedComponents: .hourAndMinute)
                        Toggle("首页提醒「发报表」（否则提醒「录工作表」）", isOn: $requiresReport)
                    }
                }

                Section("鲜艳标识色") {
                    HStack(spacing: 12) {
                        ForEach(palette, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 30, height: 30)
                                .overlay {
                                    if colorHex == hex {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .onTapGesture {
                                    colorHex = hex
                                }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("编辑班次")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let cal = Calendar.current
                        let sH = cal.component(.hour, from: startTime)
                        let sM = cal.component(.minute, from: startTime)
                        let eH = cal.component(.hour, from: endTime)
                        let eM = cal.component(.minute, from: endTime)
                        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cleanCode = String((shortCode.isEmpty ? cleanName : shortCode).prefix(1))
                        let updated = ShiftTemplate(
                            id: originalID,
                            name: cleanName.isEmpty ? "自定义班" : cleanName,
                            shortCode: cleanCode.isEmpty ? "班" : cleanCode,
                            startHour: sH, startMinute: sM,
                            endHour: eH, endMinute: eM,
                            colorHex: colorHex,
                            isRest: isRest,
                            requiresReport: isRest ? false : requiresReport
                        )
                        onSave(updated)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
