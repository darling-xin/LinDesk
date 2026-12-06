import SwiftUI
import PhotosUI
#if canImport(UIKit)
import UIKit
#endif

/// 排班导入弹窗（参照 Kyle Desk 导入体验：相册 OCR 识别、剪贴板粘贴、文本解析、二维预览微调）
struct ScheduleImportSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var myNameInput: String = ""
    @State private var weekStartDate: Date = Calendar.mondayFirst.startOfMondayWeek(for: .now)
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var rawTableText: String = ""
    @State private var parsedDrafts: [ParsedShiftDraft] = []
    @State private var isRecognizing: Bool = false
    @State private var statusMessage: String?
    @State private var errorMessage: String?

    private let calendar = Calendar.mondayFirst

    private var previewPersonNames: [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for draft in parsedDrafts {
            if seen.insert(draft.personName).inserted {
                ordered.append(draft.personName)
            }
        }
        return ordered
    }

    private var previewDates: [Date] {
        Array(Set(parsedDrafts.map { calendar.startOfDay(for: $0.date) })).sorted()
    }

    var body: some View {
        NavigationStack {
            Form {
                myIdentitySection
                importWorkspaceSection
                if !parsedDrafts.isEmpty {
                    previewDraftsSection
                }
            }
            .navigationTitle("导入排班")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear {
                myNameInput = appState.myStaffName
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task { await handlePickedPhoto(newItem) }
            }
            .alert("解析提示", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("确定", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    // MARK: - Sections

    private var myIdentitySection: some View {
        Section {
            HStack {
                Text("我的姓名")
                Spacer()
                TextField("需与排班表一致", text: $myNameInput)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(AppTheme.accent)
                    .onChange(of: myNameInput) { _, newVal in
                        let cleaned = newVal.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !cleaned.isEmpty {
                            appState.updateMyStaffName(cleaned)
                        }
                    }
            }

            DatePicker("目标周（周一）", selection: $weekStartDate, displayedComponents: .date)
                .onChange(of: weekStartDate) { _, newVal in
                    let aligned = calendar.startOfMondayWeek(for: newVal)
                    if aligned != newVal { weekStartDate = aligned }
                }
        } header: {
            Text("个人绑定与排班周期")
        } footer: {
            Text("绑定姓名后，系统会自动将你在排班表中的数据置顶高亮，并联动首页的「再上几天休息」和打卡闹钟。")
        }
    }

    private var importWorkspaceSection: some View {
        Section {
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                HStack {
                    Label("从相册选择排班表图片 (OCR 识别)", systemImage: "photo.on.rectangle")
                        .foregroundStyle(AppTheme.accent)
                    Spacer()
                    if isRecognizing {
                        ProgressView()
                    }
                }
            }
            .disabled(isRecognizing)

            #if canImport(UIKit)
            Button {
                pasteAndParseFromClipboard()
            } label: {
                Label("从剪贴板粘贴表格并解析", systemImage: "doc.on.clipboard")
            }
            #endif

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("或粘贴微信 / Excel 排班文本")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Button("填入示范排班") {
                        rawTableText = sampleTableText()
                        parseCurrentText()
                    }
                    .font(.caption)
                    .foregroundStyle(AppTheme.accent)
                }

                TextEditor(text: $rawTableText)
                    .font(.caption.monospaced())
                    .frame(minHeight: 112)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.controlRadius, style: .continuous)
                            .fill(AppTheme.raised)
                    )
            }

            HStack {
                Button("解析表格文本") {
                    parseCurrentText()
                }
                .linGlassButtonStyle(prominent: true)
                .disabled(rawTableText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Spacer()

                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(AppTheme.positive)
                }
            }
        } header: {
            Text("图片识别与文本解析")
        } footer: {
            Text("采用 Kyle Desk 二维坐标列锚点识别算法：自动匹配日期表头、跳过序号与合计行，并保留空白休息格。")
        }
    }

    private var previewDraftsSection: some View {
        let persons = previewPersonNames
        let dates = previewDates

        return Section {
            ScrollView(.horizontal, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 0) {
                    // 表头：姓名 + 日期列
                    HStack(spacing: 6) {
                        Text("姓名")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(width: 72, alignment: .leading)

                        ForEach(dates, id: \.self) { date in
                            VStack(spacing: 1) {
                                Text(weekdayShortLabel(date))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text(monthDayLabel(date))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                            .frame(width: 68)
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 8)
                    .background(AppTheme.raised)

                    ForEach(Array(persons.enumerated()), id: \.element) { rowIdx, person in
                        let isMe = person == appState.myStaffName || person.contains(appState.myStaffName)
                        HStack(spacing: 6) {
                            HStack(spacing: 4) {
                                Text(person)
                                    .font(.caption.weight(isMe ? .bold : .medium))
                                    .foregroundStyle(isMe ? AppTheme.accent : AppTheme.textPrimary)
                                    .lineLimit(1)
                                if isMe {
                                    Text("我")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(AppTheme.onAccent)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 1)
                                        .background(AppTheme.accentFill, in: Capsule())
                                }
                            }
                            .frame(width: 72, alignment: .leading)

                            ForEach(dates, id: \.self) { date in
                                if let idx = draftIndex(personName: person, date: date) {
                                    let draft = parsedDrafts[idx]
                                    let matched = appState.shifts.first(where: { $0.id == draft.matchedShiftID })
                                    let dotColor = Color(hex: matched?.colorHex ?? "#6B867E")
                                    Menu {
                                        ForEach(appState.shifts) { template in
                                            Button(template.name) {
                                                parsedDrafts[idx].matchedShiftID = template.id
                                                parsedDrafts[idx].rawShiftLabel = template.name
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(dotColor)
                                                .frame(width: 6, height: 6)
                                            Text(matched?.name ?? draft.rawShiftLabel)
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(AppTheme.textPrimary)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 68, height: 28)
                                        .background(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .fill(AppTheme.raised.opacity(0.65))
                                        )
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    Text("-")
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textMuted)
                                        .frame(width: 68)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 8)
                        .background(isMe ? AppTheme.accent.opacity(0.08) : Color.clear)

                        if rowIdx < persons.count - 1 {
                            Divider().overlay(AppTheme.hairline)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.innerCardRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.innerCardRadius, style: .continuous)
                        .strokeBorder(AppTheme.hairline, lineWidth: 1)
                )
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))

            Button {
                appState.commitImportedSchedule(drafts: parsedDrafts, weekStart: weekStartDate)
                dismiss()
            } label: {
                Label("确认导入本周排班", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .linGlassButtonStyle(prominent: true)
        } header: {
            Text("解析预览（共 \(persons.count) 人 · \(parsedDrafts.count) 条 · 点任意格可微调）")
        }
    }

    // MARK: - Actions

    private func handlePickedPhoto(_ item: PhotosPickerItem) async {
        isRecognizing = true
        statusMessage = nil
        defer { isRecognizing = false }

        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw ScheduleParseError.imageDecodingFailed
            }
            #if canImport(UIKit) && canImport(Vision)
            guard let image = UIImage(data: data) else {
                throw ScheduleParseError.imageDecodingFailed
            }
            let result = try await ScheduleParserService.parseImage(
                image,
                templates: appState.shifts,
                weekStartDate: weekStartDate
            )
            if let detectedStart = result.detectedWeekStart {
                weekStartDate = detectedStart
            }
            rawTableText = result.rawRecognizedTable
            parsedDrafts = result.drafts
            if result.drafts.isEmpty {
                errorMessage = ScheduleParseError.noRecognizedRows.localizedDescription
            } else {
                statusMessage = "\(result.recognitionMethod) · \(result.personCount) 人共 \(result.drafts.count) 条"
            }
            #else
            throw ScheduleParseError.visionUnavailable
            #endif
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func parseCurrentText() {
        let parsed = ScheduleParserService.parseTableText(
            rawTableText,
            templates: appState.shifts,
            weekStartDate: weekStartDate
        )
        if let detectedStart = parsed.detectedWeekStart {
            weekStartDate = detectedStart
        }
        parsedDrafts = parsed.drafts
        if parsed.drafts.isEmpty {
            errorMessage = ScheduleParseError.noRecognizedRows.localizedDescription
        } else {
            let persons = Set(parsed.drafts.map(\.personName)).count
            statusMessage = "成功解析 \(persons) 人共 \(parsed.drafts.count) 条"
        }
    }

    #if canImport(UIKit)
    private func pasteAndParseFromClipboard() {
        guard let pasted = UIPasteboard.general.string,
              !pasted.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "剪贴板中暂无文本，请先复制排班表格后再试。"
            return
        }
        rawTableText = pasted
        parseCurrentText()
    }
    #endif

    private func draftIndex(personName: String, date: Date) -> Int? {
        parsedDrafts.firstIndex {
            $0.personName == personName && calendar.isDate($0.date, inSameDayAs: date)
        }
    }

    private func weekdayShortLabel(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "zh_CN")
        fmt.dateFormat = "E"
        return fmt.string(from: date)
    }

    private func monthDayLabel(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "zh_CN")
        fmt.dateFormat = "M/d"
        return fmt.string(from: date)
    }

    private func sampleTableText() -> String {
        let weekDays = calendar.mondayToSundayDates(for: weekStartDate)
        let fmt = DateFormatter()
        fmt.dateFormat = "M/d"
        let headers = ["序号", "姓名"] + weekDays.enumerated().map { idx, d in
            let w = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"][idx]
            return "\(w) \(fmt.string(from: d))"
        }
        let me = appState.myStaffName
        return [
            headers.joined(separator: ", "),
            "1, \(me), 会员班, 跟诊班, 白班, 休, 会员班, 早班, 休",
            "2, 苏苏, 白班, 早班, 休, 跟诊班, 会员班, 白班, 休",
            "3, 小雅, 跟诊班, 休, 会员班, 白班, 早班, 跟诊班, 休",
            "4, 陈护士, 早班, 会员班, 白班, 跟诊班, 休, 晚班, 白班"
        ].joined(separator: "\n")
    }
}
