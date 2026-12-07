import SwiftUI

struct ScheduleView: View {
    @Environment(AppState.self) private var appState

    @State private var selectedDate: Date = Date()
    @State private var showImportSheet = false
    @State private var showTemplateEditor = false
    @State private var pickingColleague: Colleague? = nil
    @State private var confirmDeleteWeek = false
    @State private var confirmDeleteAll = false

    private let calendar = Calendar.mondayFirst

    private var weekDates: [Date] {
        calendar.mondayToSundayDates(for: selectedDate)
    }

    private var weekRangeTitle: String {
        guard let first = weekDates.first, let last = weekDates.last else { return "" }
        let df = DateFormatter()
        df.dateFormat = "M月d日"
        return "\(df.string(from: first)) - \(df.string(from: last))"
    }

    private var orderedTeam: [Colleague] {
        let me = appState.colleagues.filter(\.isMe)
        let others = appState.colleagues.filter { !$0.isMe }
        return me + others
    }

    private var hasEntriesOnSelectedDay: Bool {
        let key = DateKeyFormatter.key(for: selectedDate)
        guard let map = appState.schedule[key] else { return false }
        return !map.isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        todayTomorrowBanner
                        weekDateStrip
                        teamRosterSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("排班表")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showImportSheet = true
                    } label: {
                        Label("导入排班", systemImage: "square.and.arrow.down")
                    }

                    Menu {
                        Button {
                            showTemplateEditor = true
                        } label: {
                            Label("更改班次与时间", systemImage: "slider.horizontal.3")
                        }

                        Divider()

                        Button(role: .destructive) {
                            confirmDeleteWeek = true
                        } label: {
                            Label("删除本周排班", systemImage: "calendar.badge.minus")
                        }

                        Button(role: .destructive) {
                            confirmDeleteAll = true
                        } label: {
                            Label("删除全部排班数据", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("排班管理菜单")
                }
            }
            .sheet(isPresented: $showImportSheet) {
                ScheduleImportSheet()
            }
            .sheet(isPresented: $showTemplateEditor) {
                ShiftTemplateEditorSheet()
            }
            .sheet(item: $pickingColleague) { colleague in
                AssignColleagueShiftSheet(colleague: colleague, date: selectedDate)
            }
            .alert("删除本周排班", isPresented: $confirmDeleteWeek) {
                Button("取消", role: .cancel) {}
                Button("确认删除", role: .destructive) {
                    withAnimation {
                        appState.clearWeekSchedule(containing: selectedDate)
                    }
                }
            } message: {
                Text("将清空 \(weekRangeTitle)（周一至周日）的所有人员排班记录，班次模板与设置会保留。")
            }
            .alert("删除全部排班数据", isPresented: $confirmDeleteAll) {
                Button("取消", role: .cancel) {}
                Button("全部清空", role: .destructive) {
                    withAnimation {
                        appState.clearAllSchedules()
                    }
                }
            } message: {
                Text("确定清空所有已导入和手动排好的排班记录吗？此操作不可撤销。")
            }
        }
    }

    // MARK: - 顶部今日与明日我的班次

    private var todayTomorrowBanner: some View {
        HStack(spacing: 12) {
            mySummaryCard(
                label: "今天我上",
                date: appState.effectiveNow,
                shift: appState.todayMyShift,
                isHero: true
            )
            mySummaryCard(
                label: "明天我上",
                date: calendar.date(byAdding: .day, value: 1, to: appState.effectiveNow) ?? appState.effectiveNow,
                shift: appState.tomorrowMyShift,
                isHero: false
            )
        }
    }

    private func mySummaryCard(label: String, date: Date, shift: ShiftTemplate?, isHero: Bool) -> some View {
        let df: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_Hans_CN")
            f.dateFormat = "M/d EEE"
            return f
        }()

        return Group {
            if isHero {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(label)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(AppTheme.onHero.opacity(0.88))
                        Spacer()
                        Text(df.string(from: date))
                            .font(.system(size: 11, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.onHero.opacity(0.75))
                    }

                    Text(shift?.name ?? "未排班")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(AppTheme.onHero)

                    Text(shift?.timeRangeText ?? "点击修改或导入")
                        .font(.system(size: 12, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.onHero.opacity(0.9))
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                        .fill(AppTheme.heroSurface)
                )
            } else {
                LinCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(label)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                            Text(df.string(from: date))
                                .font(.system(size: 11, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.textMuted)
                        }

                        Text(shift?.name ?? "未排班")
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundStyle(AppTheme.accent)

                        Text(shift?.timeRangeText ?? "点击设置")
                            .font(.system(size: 12, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .onTapGesture {
            selectedDate = date
            if let me = appState.colleagues.first(where: \.isMe) {
                pickingColleague = me
            }
        }
    }

    // MARK: - 周一至周日 7 天切换条

    private var weekDateStrip: some View {
        let dayNumFmt: DateFormatter = {
            let f = DateFormatter()
            f.dateFormat = "d"
            return f
        }()
        let weekFmt: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_Hans_CN")
            f.dateFormat = "E"
            return f
        }()

        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    if let prev = calendar.date(byAdding: .day, value: -7, to: selectedDate) {
                        withAnimation(.snappy) { selectedDate = prev }
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(AppTheme.card, in: Circle())
                }
                .buttonStyle(.plain)

                Spacer()

                Text(weekRangeTitle)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.textSecondary)

                if calendar.startOfMondayWeek(for: selectedDate) != calendar.startOfMondayWeek(for: appState.effectiveNow) {
                    Button("回本周") {
                        withAnimation(.snappy) { selectedDate = appState.effectiveNow }
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: AppTheme.tagRadius, style: .continuous))
                }

                Spacer()

                Button {
                    if let next = calendar.date(byAdding: .day, value: 7, to: selectedDate) {
                        withAnimation(.snappy) { selectedDate = next }
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(AppTheme.card, in: Circle())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                ForEach(weekDates, id: \.self) { day in
                    let isSelected = calendar.isDate(day, inSameDayAs: selectedDate)
                    let isToday = calendar.isDate(day, inSameDayAs: appState.effectiveNow)
                    let myShift = appState.shift(for: appState.myID, on: day)

                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedDate = day
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(isToday ? "今天" : weekFmt.string(from: day))
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(isSelected ? AppTheme.onAccent.opacity(0.85) : AppTheme.textMuted)
                            Text(dayNumFmt.string(from: day))
                                .font(.callout.weight(.bold).monospacedDigit())
                                .foregroundStyle(isSelected ? AppTheme.onAccent : AppTheme.textPrimary)
                            Circle()
                                .fill(isSelected ? AppTheme.onAccent : (myShift != nil ? Color(hex: myShift!.colorHex) : Color.clear))
                                .frame(width: 5, height: 5)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 64)
                        .background(
                            isSelected ? AppTheme.accentFill : AppTheme.card,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .overlay {
                            if !isSelected {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(isToday ? AppTheme.accent : AppTheme.hairline, lineWidth: isToday ? 1.5 : 1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 全员排班列表

    private var teamRosterSection: some View {
        let dateStr: String = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_Hans_CN")
            f.dateFormat = "M月d日 EEEE"
            return f.string(from: selectedDate)
        }()

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("\(dateStr) 全员班次")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                if hasEntriesOnSelectedDay {
                    Text("点击班次可微调")
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textMuted)
                }
            }

            if !hasEntriesOnSelectedDay {
                LinCard {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.system(size: 32))
                            .foregroundStyle(AppTheme.accent)
                        Text("当日暂无排班数据")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("可上传排班表截图或粘贴微信表格一键解析导入")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textMuted)
                            .multilineTextAlignment(.center)
                        Button {
                            showImportSheet = true
                        } label: {
                            Label("导入排班表", systemImage: "photo.on.rectangle")
                        }
                        .linGlassButtonStyle(prominent: true)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
            } else {
                ForEach(orderedTeam) { person in
                    let shift = appState.shift(for: person.id, on: selectedDate)
                    let dotColor = Color(hex: shift?.colorHex ?? "#6B867E")

                    Button {
                        pickingColleague = person
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(person.isMe ? AppTheme.accentFill : AppTheme.raised)
                                .frame(width: 36, height: 36)
                                .overlay {
                                    Text(String(person.name.prefix(1)))
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(person.isMe ? AppTheme.onAccent : AppTheme.textPrimary)
                                }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(person.name)
                                        .font(.system(size: 15, weight: person.isMe ? .bold : .semibold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    if person.isMe {
                                        Text("本人")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(AppTheme.onAccent)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(AppTheme.accentFill, in: RoundedRectangle(cornerRadius: AppTheme.tagRadius, style: .continuous))
                                    }
                                }
                                Text(person.role)
                                    .font(.system(size: 12))
                                    .foregroundStyle(AppTheme.textMuted)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 3) {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(dotColor)
                                        .frame(width: 6, height: 6)
                                    Text(shift?.name ?? "未排班")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(AppTheme.raised, in: RoundedRectangle(cornerRadius: AppTheme.tagRadius, style: .continuous))

                                if let shift, !shift.isRestLike {
                                    Text(shift.timeRangeText)
                                        .font(.system(size: 11, weight: .medium))
                                        .monospacedDigit()
                                        .foregroundStyle(AppTheme.textMuted)
                                }
                            }
                        }
                        .padding(14)
                        .background(
                            person.isMe ? AppTheme.accent.opacity(0.08) : AppTheme.card,
                            in: RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                        )
                        .overlay(alignment: .leading) {
                            if person.isMe {
                                Capsule()
                                    .fill(AppTheme.accentFill)
                                    .frame(width: 3.5)
                                    .padding(.vertical, 10)
                                    .padding(.leading, 3)
                            }
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                                .strokeBorder(person.isMe ? AppTheme.accent.opacity(0.32) : AppTheme.hairline, lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct AssignColleagueShiftSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let colleague: Colleague
    let date: Date

    var body: some View {
        let current = appState.shift(for: colleague.id, on: date)
        NavigationStack {
            List {
                Section("选择 \(colleague.name) 的班次") {
                    ForEach(appState.shifts) { shift in
                        Button {
                            appState.setShift(shift.id, for: colleague.id, on: date)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(Color(hex: shift.colorHex))
                                    .frame(width: 10, height: 10)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(shift.name)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text(shift.timeRangeText)
                                        .font(.system(size: 12))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if current?.id == shift.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppTheme.accent)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("修改当日排班")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
