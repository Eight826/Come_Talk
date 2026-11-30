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

    @State private var viewModel = TasksViewModel()

    var body: some View {
        ZStack(alignment: .top) {
            AmbientOrbBackground(isActive: isActive)

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xxl) {
                    header
                    checkinCard

                    if viewModel.isLoading {
                        ProgressView()
                            .tint(AppTheme.primary)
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
        .onAppear {
            if let userId = session.userId {
                viewModel.start(userId: userId)
            }
        }
        .onChange(of: isActive) { _, active in
            // 跨日後回到任務頁時改聽新一天的進度（同一天不會重新連線）
            if active, let userId = session.userId {
                viewModel.start(userId: userId)
            }
        }
        .onChange(of: session.userId) { _, newValue in
            viewModel.stop()
            if let newValue {
                viewModel.start(userId: newValue)
            }
        }
        .onDisappear { viewModel.stop() }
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
                .foregroundStyle(AppTheme.label)
                .accessibilityAddTraits(.isHeader)
            Text("小島等級 \(islandGrowth.level) · 每天一點點就好")
                .font(AppFont.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
        }
    }

    private var emptyState: some View {
        VStack(spacing: AppSpacing.s) {
            Image(systemName: "sparkles")
                .font(.system(size: 28))
                .foregroundStyle(AppTheme.tertiary)
            Text("目前沒有進行中的任務")
                .font(AppFont.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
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
                    .foregroundStyle(AppTheme.label)
                Spacer()
                if viewModel.hasCheckedInToday {
                    Label("已打卡", systemImage: "checkmark.circle.fill")
                        .font(AppFont.footnote.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                        .transition(.opacity.combined(with: .scale))
                }
            }

            HStack(spacing: AppSpacing.s) {
                ForEach(MascotMood.allCases) { mood in
                    moodButton(mood)
                }
            }
        }
        .padding(18)
        .glassSurface(cornerRadius: AppRadius.card)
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
                Image(systemName: mood.systemImageName)
                    .font(.system(size: 22))
                    .foregroundStyle(isChosen ? .white : mood.tint)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(isChosen ? mood.tint : mood.tint.opacity(0.12)))
                Text(mood.rawValue)
                    .font(AppFont.footnote.weight(isChosen ? .semibold : .regular))
                    .foregroundStyle(isChosen ? AppTheme.label : AppTheme.secondaryLabel)
            }
            .frame(maxWidth: .infinity, minHeight: 76)
            .opacity(isLocked && !isChosen ? 0.45 : 1)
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
                .glassSurface(cornerRadius: AppRadius.card)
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
                        .foregroundStyle(claimed ? AppTheme.secondaryLabel : AppTheme.label)
                    Spacer(minLength: 4)
                    Text("\(current)/\(definition.goal)")
                        .font(AppFont.footnote.monospacedDigit())
                        .foregroundStyle(AppTheme.secondaryLabel)
                }
                GradientProgressBar(progress: Double(current) / Double(max(definition.goal, 1)), height: 5)
                Text("+\(definition.rewardXP) XP")
                    .font(AppFont.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.accent)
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
                .foregroundStyle(AppTheme.primary.opacity(0.6))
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
                .background(Capsule().fill(AppTheme.primary))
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
                    .foregroundStyle(AppTheme.accent)
                    .frame(minWidth: 72, minHeight: 36)
                    .background(Capsule().fill(AppTheme.primary.opacity(0.1)))
                    .frame(minHeight: AppSpacing.minTouch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle(scale: 0.94))
        } else {
            Text("未完成")
                .font(AppFont.footnote)
                .foregroundStyle(AppTheme.secondaryLabel)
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
                .background(Capsule().fill(AppTheme.primary))
                .shadow(color: AppTheme.primary.opacity(0.25), radius: 12, y: 6)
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
    TasksView()
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
}
