import SwiftUI

struct CalendarCountdownSection: View {
    @Environment(AppState.self) private var appState

    @State private var displayedMonth: Date = Date()
    @State private var selectedDate: Date = Date()
    @State private var showAddEventSheet = false

    private let weekdayHeaders = ["一", "二", "三", "四", "五", "六", "日"]
    private let twoColumnGrid = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var monthTitle: String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hans_CN")
        df.dateFormat = "yyyy年M月"
        return df.string(from: displayedMonth)
    }

    private var sortedEvents: [CountdownEvent] {
        appState.countdownEvents.sorted {
            $0.daysRemaining(from: appState.effectiveNow) < $1.daysRemaining(from: appState.effectiveNow)
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            monthlyCalendarCard
            selectedDayDetailBanner
            countdownSquareGridSection
        }
        .sheet(isPresented: $showAddEventSheet) {
            AddCountdownEventSheet()
        }
    }

    private var monthlyCalendarCard: some View {
        let days = makeMonthGridDates(for: displayedMonth)
        let cal = Calendar.mondayFirst

        return LinCard {
            VStack(spacing: 14) {
                HStack {
                    Text(monthTitle)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            displayedMonth = cal.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(AppTheme.textSecondary)
                                .frame(width: 30, height: 30)
                                .background(AppTheme.raised, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button("今天") {
                            displayedMonth = appState.effectiveNow
                            selectedDate = appState.effectiveNow
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.raised, in: Capsule())

                        Button {
                            displayedMonth = cal.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(AppTheme.textSecondary)
                                .frame(width: 30, height: 30)
                                .background(AppTheme.raised, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                    ForEach(weekdayHeaders, id: \.self) { label in
                        Text(label)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.textMuted)
                    }

                    ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                        if let date {
                            let isToday = cal.isDate(date, inSameDayAs: appState.effectiveNow)
                            let isSelected = cal.isDate(date, inSameDayAs: selectedDate)
                            let shift = appState.shift(for: appState.myID, on: date)
                            let hasEvent = appState.countdownEvents.contains {
                                cal.isDate($0.nextOccurrence(from: appState.effectiveNow), inSameDayAs: date)
                            }

                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                    selectedDate = date
                                }
                            } label: {
                                VStack(spacing: 3) {
                                    Text("\(cal.component(.day, from: date))")
                                        .font(.system(size: 14, weight: isToday || isSelected ? .bold : .medium, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(isSelected ? AppTheme.onAccent : (isToday ? AppTheme.accent : AppTheme.textPrimary))

                                    HStack(spacing: 3) {
                                        if let shift {
                                            Text(shift.shortCode)
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(isSelected ? AppTheme.onAccent.opacity(0.9) : Color(hex: shift.colorHex))
                                        }
                                        if hasEvent {
                                            Circle()
                                                .fill(isSelected ? AppTheme.onAccent : AppTheme.accent)
                                                .frame(width: 4, height: 4)
                                        }
                                    }
                                    .frame(height: 11)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(
                                    isSelected ? AppTheme.accentFill : (isToday ? AppTheme.raised : Color.clear),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            Color.clear.frame(height: 44)
                        }
                    }
                }
            }
        }
    }

    private var selectedDayDetailBanner: some View {
        let cal = Calendar.mondayFirst
        let df: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_Hans_CN")
            f.dateFormat = "M月d日 EEEE"
            return f
        }()
        let shift = appState.shift(for: appState.myID, on: selectedDate)
        let eventsToday = appState.countdownEvents.filter {
            cal.isDate($0.nextOccurrence(from: appState.effectiveNow), inSameDayAs: selectedDate)
        }

        return LinCard {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(df.string(from: selectedDate))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    if eventsToday.isEmpty {
                        Text(shift != nil ? "当日我的班次：\(shift!.name) (\(shift!.timeRangeText))" : "当日暂无特别倒计时")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        Text(eventsToday.map(\.title).joined(separator: " · "))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                    }
                }
                Spacer()
                Button {
                    showAddEventSheet = true
                } label: {
                    Label("记日子", systemImage: "plus")
                        .font(.system(size: 12, weight: .bold))
                }
                .linGlassButtonStyle(prominent: true)
            }
        }
    }

    /// 生日与重要倒计时：双列方形描边卡片网格（匹配 Kyle Desk 方形卡片风格）
    private var countdownSquareGridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("生日与重要倒计时")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("生日每年自动循环 · 长按或点图标删除")
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.textMuted)
                }
                Spacer()
                Button {
                    showAddEventSheet = true
                } label: {
                    Label("新增", systemImage: "plus.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                }
                .buttonStyle(.plain)
            }

            if sortedEvents.isEmpty {
                LinCard {
                    Text("暂无倒计时，点击右上角添加生日或重要日")
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.textMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
            } else {
                LazyVGrid(columns: twoColumnGrid, spacing: 12) {
                    ForEach(sortedEvents) { event in
                        countdownSquareCard(event)
                            .contextMenu {
                                Button(role: .destructive) {
                                    withAnimation {
                                        appState.deleteCountdownEvent(event.id)
                                    }
                                } label: {
                                    Label("删除倒计时", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
    }

    private func countdownSquareCard(_ event: CountdownEvent) -> some View {
        let days = event.daysRemaining(from: appState.effectiveNow)
        let isNear = days <= 3
        let nextDate = event.nextOccurrence(from: appState.effectiveNow)
        let df: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_Hans_CN")
            f.dateFormat = "yyyy/M/d"
            return f
        }()

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(AppTheme.raised)
                        .frame(width: 32, height: 32)
                    Image(systemName: event.category.symbolName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                }

                Spacer()

                Menu {
                    Button(role: .destructive) {
                        withAnimation {
                            appState.deleteCountdownEvent(event.id)
                        }
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                } label: {
                    Text(event.repeatsYearly ? "\(event.category.rawValue) · 每年" : event.category.rawValue)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(AppTheme.textMuted)
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 8)

            Text(event.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if days == 0 {
                    Text("今天")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                } else {
                    Text("\(days)")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(isNear ? AppTheme.accent : AppTheme.textPrimary)
                    Text("天")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
            .padding(.top, 4)

            Text(df.string(from: nextDate))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(AppTheme.textMuted)
                .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .aspectRatio(1, contentMode: .fit)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .fill(AppTheme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardRadius, style: .continuous)
                .strokeBorder(isNear ? AppTheme.accent.opacity(0.45) : AppTheme.hairline, lineWidth: isNear ? 1.5 : 1)
        )
    }

    private func makeMonthGridDates(for month: Date) -> [Date?] {
        let cal = Calendar.mondayFirst
        guard let range = cal.range(of: .day, in: .month, for: month),
              let firstDay = cal.date(from: cal.dateComponents([.year, .month], from: month)) else {
            return []
        }
        let weekday = cal.component(.weekday, from: firstDay)
        let leadingEmpty = (weekday + 5) % 7
        var cells: [Date?] = Array(repeating: nil, count: leadingEmpty)
        for day in range {
            if let d = cal.date(byAdding: .day, value: day - 1, to: firstDay) {
                cells.append(d)
            }
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }
}

private struct AddCountdownEventSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    @State private var category: CountdownCategory = .birthday
    @State private var repeatsYearly = true
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("倒计时详情") {
                    TextField("标题（如：妈妈生日 / 周年纪念）", text: $title)
                    Picker("分类", selection: $category) {
                        ForEach(CountdownCategory.allCases) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                    DatePicker("目标日期", selection: $date, displayedComponents: .date)
                    Toggle("每年自动循环倒计时", isOn: $repeatsYearly)
                    TextField("备注（可选）", text: $note)
                }
            }
            .navigationTitle("添加倒计时")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        appState.addCountdownEvent(
                            title: title,
                            date: date,
                            category: category,
                            repeatsYearly: repeatsYearly,
                            note: note
                        )
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.bold)
                }
            }
        }
    }
}
