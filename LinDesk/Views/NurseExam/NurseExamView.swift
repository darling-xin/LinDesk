import SwiftUI

struct NurseExamView: View {
    @Environment(AppState.self) private var appState

    @State private var selectedSubject: StudySubject? = nil
    @State private var showExamDateSheet = false
    @State private var showAddTaskSheet = false

    private var filteredTasks: [StudyTask] {
        guard let selectedSubject else { return appState.studyTasks }
        return appState.studyTasks.filter { $0.subject == selectedSubject }
    }

    private var completedCount: Int {
        appState.studyTasks.filter(\.isCompleted).count
    }

    private var completionRatio: Double {
        guard !appState.studyTasks.isEmpty else { return 0 }
        return Double(completedCount) / Double(appState.studyTasks.count)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        examCountdownHeroCard
                        subjectFilterStrip
                        studyChecklistCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("护考冲刺")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showExamDateSheet = true
                    } label: {
                        Image(systemName: "calendar.badge.exclamationmark")
                    }
                    .accessibilityLabel("设置考试日期")

                    Button {
                        showAddTaskSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .accessibilityLabel("添加学习任务")
                }
            }
            .sheet(isPresented: $showExamDateSheet) {
                ExamDateEditorSheet()
            }
            .sheet(isPresented: $showAddTaskSheet) {
                AddStudyTaskSheet()
            }
        }
    }

    private var examCountdownHeroCard: some View {
        let days = appState.nurseExamConfig.daysRemaining(from: appState.effectiveNow)
        let progress = appState.nurseExamConfig.progressRatio(from: appState.effectiveNow)
        let dateFormatter: DateFormatter = {
            let df = DateFormatter()
            df.locale = Locale(identifier: "zh_Hans_CN")
            df.dateFormat = "yyyy年M月d日"
            return df
        }()

        return LinCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(appState.nurseExamConfig.examTitle)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("目标日期：\(dateFormatter.string(from: appState.nurseExamConfig.examDate))")
                            .font(.system(size: 12, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Button {
                        showExamDateSheet = true
                    } label: {
                        Text("修改日期")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(AppTheme.raised, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                HStack(alignment: .lastTextBaseline, spacing: 12) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(days)")
                            .font(.system(size: 46, weight: .black, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.accent)
                        Text("天")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Label("连续打卡 \(appState.studyStreakDays) 天", systemImage: "flame.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(AppTheme.raised, in: Capsule())

                        Text("今日完成 \(completedCount)/\(appState.studyTasks.count) 项")
                            .font(.system(size: 12, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(AppTheme.raised)
                            .frame(height: 8)
                        Capsule()
                            .fill(AppTheme.accentFill)
                            .frame(width: max(16, geo.size.width * progress), height: 8)
                    }
                }
                .frame(height: 8)
            }
        }
    }

    private var subjectFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterPill(title: "全部科目", subject: nil)
                ForEach(StudySubject.allCases) { subject in
                    filterPill(title: subject.rawValue, subject: subject)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func filterPill(title: String, subject: StudySubject?) -> some View {
        let active = selectedSubject == subject
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                selectedSubject = subject
            }
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(active ? AppTheme.onAccent : AppTheme.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(active ? AppTheme.accentFill : AppTheme.card, in: Capsule())
                .overlay {
                    if !active {
                        Capsule().strokeBorder(AppTheme.hairline, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    private var studyChecklistCard: some View {
        LinCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("每日学习任务")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("完成率 \(Int(round(completionRatio * 100)))%")
                            .font(.system(size: 12, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.textMuted)
                    }

                    Spacer()

                    Button {
                        withAnimation(.spring) {
                            appState.resetDailyStudyChecklist()
                        }
                    } label: {
                        Label("开启明日打卡", systemImage: "arrow.counterclockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.raised, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                if filteredTasks.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "checklist")
                            .font(.system(size: 28))
                            .foregroundStyle(AppTheme.textMuted)
                        Text("该科目下暂时没有任务，点右上角 + 添加吧")
                            .font(.system(size: 13))
                            .foregroundStyle(AppTheme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                } else {
                    VStack(spacing: 10) {
                        ForEach(filteredTasks) { task in
                            StudyTaskRow(
                                task: task,
                                onToggle: {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                                        appState.toggleStudyTask(task.id)
                                    }
                                },
                                onDelete: {
                                    withAnimation {
                                        appState.studyTasks.removeAll { $0.id == task.id }
                                        appState.persist()
                                    }
                                }
                            )
                        }
                    }
                }
            }
        }
    }
}

private struct StudyTaskRow: View {
    let task: StudyTask
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(task.isCompleted ? AppTheme.positive : AppTheme.accent)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.system(size: 15, weight: .semibold))
                    .strikethrough(task.isCompleted, color: AppTheme.textMuted)
                    .foregroundStyle(task.isCompleted ? AppTheme.textMuted : AppTheme.textPrimary)

                HStack(spacing: 8) {
                    Text(task.subject.rawValue)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AppTheme.raised, in: Capsule())

                    Text(task.targetHint)
                        .font(.system(size: 11, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.textMuted)
                }
            }

            Spacer()

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("删除任务")
        }
        .padding(12)
        .background(
            task.isCompleted ? AppTheme.raised.opacity(0.45) : AppTheme.card,
            in: RoundedRectangle(cornerRadius: AppTheme.innerCardRadius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.innerCardRadius, style: .continuous)
                .strokeBorder(AppTheme.hairline, lineWidth: 1)
        }
    }
}

private struct ExamDateEditorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var date: Date = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("护考目标信息") {
                    TextField("考试名称", text: $title)
                    DatePicker("考试日期", selection: $date, displayedComponents: .date)
                }
            }
            .navigationTitle("设置护考倒计时")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        appState.nurseExamConfig.examTitle = title.isEmpty ? "护士执业资格考试" : title
                        appState.nurseExamConfig.examDate = date
                        appState.persist()
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                title = appState.nurseExamConfig.examTitle
                date = appState.nurseExamConfig.examDate
            }
        }
    }
}

private struct AddStudyTaskSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var subject: StudySubject = .professionalPractice
    @State private var targetHint: String = "30 题"

    var body: some View {
        NavigationStack {
            Form {
                Section("学习任务内容") {
                    TextField("例如：儿科护理学高频考点精刷", text: $title)
                    Picker("所属科目", selection: $subject) {
                        ForEach(StudySubject.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    TextField("目标量（如：40 题 / 45 分钟）", text: $targetHint)
                }
            }
            .navigationTitle("新增每日任务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        appState.addStudyTask(title: title, subject: subject, targetHint: targetHint)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.bold)
                }
            }
        }
    }
}
