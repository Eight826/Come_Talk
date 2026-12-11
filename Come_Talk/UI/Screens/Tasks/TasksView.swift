//
//  TasksView.swift
//  Come_Talk
//
//  任務分頁 — 今日心情打卡、每日／里程碑任務與領取 XP。
//

import SwiftUI

struct TasksView: View {
    /// 是否為目前顯示的分頁
    var isActive: Bool = true
    /// 未完成的聊天任務可以直接「去聊聊」
    var onStartChat: () -> Void = {}

    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth

    /// 由 MainTabView 共用，首頁的「今日小目標」也讀同一份資料，不重複監聽
    let viewModel: TasksViewModel

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(light: 0xDFE9FF, dark: 0x171932),
                         Color(light: 0xEAE7FA, dark: 0x201E37), IslandStyle.canvas],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xxl) {
                    header
                    if !viewModel.isLoading && viewModel.dailyCompletion.total > 0 {
                        summaryCard
                            .tutorialTarget(.tasksSummary)
                    }
                    checkinCard
                        .tutorialTarget(.tasksCheckin)

                    if viewModel.isLoading {
                        ProgressView()
                            .tint(IslandStyle.button)
                            .frame(maxWidth: .infinity)
                            .padding(.top, AppSpacing.xl)
                    } else if viewModel.definitions.isEmpty {
                        emptyState
                    } else {
                        taskSection(title: "每日任務", type: .daily)
                        taskSection(title: "成長里程碑", type: .milestone)
                    }
                }
                .padding(.horizontal, AppSpacing.page)
                .padding(.top, AppSpacing.s)
                .padding(.bottom, AppSpacing.xxl)
            }
            .scrollIndicators(.hidden)

            toast
        }
        .onChange(of: isActive) { _, active in
            // 跨日後回到任務頁時改聽新一天的進度（同一天不會重新連線）
            if active, let userId = session.userId {
                viewModel.start(userId: userId)
            }
        }
        .animation(AppMotion.standard, value: viewModel.toastMessage)
        .alert(
            "發生錯誤",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("確定", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - 標題

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("任務")
                .font(AppFont.largeTitle)
                .foregroundStyle(IslandStyle.ink)
                .accessibilityAddTraits(.isHeader)
            Text("小島等級 \(islandGrowth.level) · 每天一點點就好")
                .font(AppFont.subheadline)
                .foregroundStyle(IslandStyle.muted)
        }
    }

    // MARK: - 今日進度

    private var summaryCard: some View {
        let completion = viewModel.dailyCompletion
        let claimable = viewModel.claimableXP
        return HStack(spacing: AppSpacing.l) {
            ProgressRing(
                progress: Double(completion.done) / Double(max(completion.total, 1)),
                lineWidth: 7,
                label: "\(completion.done)/\(completion.total)"
            )
            .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: 3) {
                Text(completion.done == completion.total ? "今天的任務都完成了" : "今天完成 \(completion.done) 個任務")
                    .font(AppFont.headline)
                    .foregroundStyle(IslandStyle.ink)
                Group {
                    if claimable > 0 {
                        Text("還有 ") + Text("+\(claimable) XP").bold().foregroundColor(IslandStyle.violet) + Text(" 可以領取")
                    } else {
                        Text("每完成一個就離升級更近一點")
                    }
                }
                .font(AppFont.footnote)
                .foregroundStyle(IslandStyle.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, AppSpacing.l)
        .islandCard()
        .accessibilityElement(children: .combine)
    }

    private var emptyState: some View {
        VStack(spacing: AppSpacing.s) {
            Image(systemName: "sparkles")
                .font(.system(size: 28))
                .foregroundStyle(AppTheme.tertiary)
            Text("目前沒有進行中的任務")
                .font(AppFont.subheadline)
                .foregroundStyle(IslandStyle.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, AppSpacing.xl)
    }

    // MARK: - 心情打卡

    private var checkinCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("今天的心情")
                    .font(AppFont.headline)
                    .foregroundStyle(IslandStyle.ink)
                Spacer()
                if viewModel.hasCheckedInToday {
                    Label("已打卡", systemImage: "checkmark.circle.fill")
                        .font(AppFont.footnote.weight(.semibold))
                        .foregroundStyle(IslandStyle.violet)
                        .transition(.opacity.combined(with: .scale))
                }
            }

            HStack(spacing: AppSpacing.s) {
                ForEach(MascotMood.allCases) { mood in
                    moodButton(mood)
                }
            }
        }
        .padding(14)
        .islandCard()
        .animation(AppMotion.standard, value: viewModel.todayCheckinMood)
        .sensoryFeedback(.success, trigger: viewModel.todayCheckinMood)
    }

    private func moodButton(_ mood: MascotMood) -> some View {
        let isChosen = viewModel.todayCheckinMood == mood
        let isLocked = viewModel.hasCheckedInToday || viewModel.isCheckingIn

        return Button {
            guard let userId = session.userId else { return }
            Task { await viewModel.checkIn(mood: mood, userId: userId) }
        } label: {
            VStack(spacing: 6) {
                Image(mood.ariaArtwork)
                    .resizable().scaledToFit()
                    .frame(maxWidth: 54, maxHeight: 54)
                    .opacity(isLocked && !isChosen ? 0.60 : 1)
                    .saturation(isLocked && !isChosen ? 0.52 : 1)
                    .accessibilityHidden(true)
                Text(mood.rawValue)
                    .font(AppFont.footnote.weight(isChosen ? .semibold : .regular))
                    .foregroundStyle(isChosen ? IslandStyle.violet : IslandStyle.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 98)
            .background {
                RoundedRectangle(cornerRadius: 14)
                    .fill(isChosen ? IslandStyle.lilac : IslandStyle.lilac.opacity(isLocked ? 0 : 0.46))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(isChosen ? IslandStyle.violet : .clear, lineWidth: 2)
                    }
            }
            .overlay(alignment: .topTrailing) {
                if isChosen {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(IslandStyle.violet)
                        .background(Circle().fill(IslandStyle.paper))
                        .padding(4)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.92))
        .disabled(isLocked)
        .accessibilityLabel("心情打卡：\(mood.rawValue)")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    // MARK: - 任務

    @ViewBuilder
    private func taskSection(title: String, type: TaskType) -> some View {
        let items = viewModel.definitions.filter { $0.type == type }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.s) {
                SectionCaption(title: title)
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, definition in
                        if index > 0 {
                            Rectangle().fill(AppTheme.separator).frame(height: 1).padding(.leading, AppSpacing.l)
                        }
                        taskRow(definition)
                    }
                }
                .islandCard()
                .tutorialTarget(type == .daily ? .tasksDaily : .tasksMilestone)
            }
        }
    }

    private func taskRow(_ definition: TaskDefinition) -> some View {
        let progress = viewModel.progress(for: definition)
        let current = min(progress?.progress ?? 0, definition.goal)
        let completed = progress?.completed ?? false
        let claimed = progress?.claimed ?? false

        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(definition.title)
                        .font(AppFont.body)
                        .foregroundStyle(claimed ? IslandStyle.muted : IslandStyle.ink)
                    Spacer(minLength: 4)
                    Text("\(current)/\(definition.goal)")
                        .font(AppFont.footnote.monospacedDigit())
                        .foregroundStyle(IslandStyle.muted)
                }
                GradientProgressBar(progress: Double(current) / Double(max(definition.goal, 1)), height: 5)
                Text("+\(definition.rewardXP) XP")
                    .font(AppFont.footnote.weight(.medium))
                    .foregroundStyle(IslandStyle.violet)
            }

            trailingAction(definition, completed: completed, claimed: claimed)
        }
        .padding(.horizontal, AppSpacing.l)
        .padding(.vertical, 14)
    }

    @ViewBuilder
    private func trailingAction(_ definition: TaskDefinition, completed: Bool, claimed: Bool) -> some View {
        if claimed {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 24))
                .foregroundStyle(IslandStyle.button.opacity(0.6))
                .frame(minWidth: 72, minHeight: AppSpacing.minTouch)
                .accessibilityLabel("已領取")
        } else if completed {
            Button {
                guard let userId = session.userId else { return }
                Task {
                    let reward = await viewModel.claim(definition, userId: userId)
                    islandGrowth.applyXPGain(reward)
                }
            } label: {
                Group {
                    if viewModel.isClaiming(definition) {
                        ProgressView().tint(.white)
                    } else {
                        Text("領取")
                            .font(AppFont.subheadline.weight(.semibold))
                    }
                }
                .foregroundStyle(.white)
                .frame(minWidth: 72, minHeight: 36)
                .background(Capsule().fill(IslandStyle.button))
                .frame(minHeight: AppSpacing.minTouch)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle(scale: 0.94))
            .disabled(viewModel.isClaiming(definition))
            .accessibilityLabel("領取 \(definition.rewardXP) XP")
        } else if definition.metric != .checkin {
            Button(action: onStartChat) {
                Text("去聊聊")
                    .font(AppFont.subheadline.weight(.semibold))
                    .foregroundStyle(IslandStyle.violet)
                    .frame(minWidth: 72, minHeight: 36)
                    .background(Capsule().fill(IslandStyle.button.opacity(0.1)))
                    .frame(minHeight: AppSpacing.minTouch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle(scale: 0.94))
        } else {
            Text("未完成")
                .font(AppFont.footnote)
                .foregroundStyle(IslandStyle.muted)
                .frame(minWidth: 72, minHeight: AppSpacing.minTouch)
        }
    }

    // MARK: - 提示

    @ViewBuilder
    private var toast: some View {
        if let message = viewModel.toastMessage {
            Label(message, systemImage: "sparkles")
                .font(AppFont.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, AppSpacing.l)
                .frame(minHeight: 40)
                .background(Capsule().fill(IslandStyle.button))
                .shadow(color: IslandStyle.button.opacity(0.25), radius: 12, y: 6)
                .padding(.top, AppSpacing.s)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task(id: message) {
                    try? await Task.sleep(for: .seconds(2))
                    viewModel.toastMessage = nil
                }
        }
    }
}

#Preview {
    TasksView(viewModel: TasksViewModel())
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
}
