//
//  HomeView.swift
//  Come_Talk
//
//  前端：首頁主畫面 — 標題、成長卡、情緒島、裝飾物欄。
//

import SwiftUI

/// 首頁 — 心理健康 App 的情緒動態島入口
struct HomeView: View {
    /// 是否為目前顯示的分頁；看不到時暫停 3D 島嶼與背景動畫
    var isActive: Bool = true
    /// 首頁與任務頁共用的任務資料（今日小目標用）
    var tasksViewModel: TasksViewModel
    /// 切換分頁（今日小目標、吉祥物對話泡泡）
    var onSelectTab: (AppTab) -> Void = { _ in }

    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth
    @Environment(IslandDecorationPlacementStore.self) private var decorationStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var viewModel = HomeViewModel()
    #if DEBUG
    @State private var showTestSheet = false
    #endif

    private var isHatched: Bool {
        islandGrowth.isHatched || islandGrowth.pendingMerge != nil
    }

    private var growthProgress: IslandGrowthProgress {
        islandGrowth.growthProgress
    }

    private var isNight: Bool {
        viewModel.timeOfDay == .night || colorScheme == .dark
    }

    private var backgroundPalette: AmbientOrbBackground.Palette {
        if isNight { return .night }
        return isHatched ? .standard : .dreamy
    }

    private var decorationInventory: IslandDecorationInventory {
        let unlocked = decorationStore.unlockedInventory(
            sessionCount: islandGrowth.scenerySessionCount,
            isHatched: isHatched,
            level: islandGrowth.level
        )
        return decorationStore.remainingInventory(unlocked: unlocked)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        @Bindable var decorationStore = decorationStore

        ZStack {
            AmbientOrbBackground(palette: backgroundPalette, isActive: isActive)

            if isNight {
                StaticStarField()
            }

            if isHatched && isActive {
                WeatherOverlayView(weather: viewModel.weather, timeOfDay: viewModel.timeOfDay)
            }

            VStack(spacing: AppSpacing.m + 2) {
                headerRow

                levelCard
                    .tutorialTarget(.homeLevel)
                    #if DEBUG
                    .onLongPressGesture {
                        showTestSheet = true
                    }
                    #endif

                EmotionIslandView(
                    isHatched: isHatched,
                    mascotMood: viewModel.mascotMood,
                    isPaused: !isActive
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .tutorialTarget(.homeIsland)
                .overlay(alignment: .topTrailing) {
                    if decorationStore.selectedKind == nil {
                        mascotBubble
                            .padding(.top, AppSpacing.xl)
                            .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .bottomLeading)))
                    }
                }

                if decorationStore.selectedKind == nil {
                    todayStrip
                        .tutorialTarget(.homeToday)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                if isHatched {
                    HomeDecorationInventoryBar(
                        inventory: decorationInventory,
                        selectedKind: $decorationStore.selectedKind,
                        isActive: isActive
                    )
                    .tutorialTarget(.homeDecorations)
                }
            }
            .padding(.horizontal, AppSpacing.page)
            .padding(.top, AppSpacing.s)
            .padding(.bottom, AppSpacing.s)
            .animation(AppMotion.standard, value: decorationStore.selectedKind)
        }
        #if DEBUG
        .sheet(isPresented: $showTestSheet) {
            testSheetContent
        }
        #endif
        .task {
            await viewModel.loadHomeProfile(userId: session.userId)
        }
        .onAppear {
            islandGrowth.playMergeAnimationIfNeeded()
            viewModel.mascotMood = islandGrowth.mascotMood
        }
        .onChange(of: isActive) { _, active in
            guard active else { return }
            islandGrowth.playMergeAnimationIfNeeded()
            // 聊完回來時更新連續天數
            Task { await viewModel.loadHomeProfile(userId: session.userId) }
        }
        .onChange(of: islandGrowth.mascotMood) { _, mood in
            viewModel.mascotMood = mood
        }
        .onChange(of: isHatched) { _, hatched in
            if !hatched {
                decorationStore.clearSelection()
            }
        }
        .onChange(of: islandGrowth.isMergeAnimationActive) { _, active in
            if active {
                decorationStore.clearSelection()
            }
        }
    }

    // MARK: - 標題列

    private var headerRow: some View {
        HStack(alignment: .bottom, spacing: AppSpacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.greeting)
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
                Text(viewModel.islandTitle)
                    .font(AppFont.largeTitle)
                    .foregroundStyle(AppTheme.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
            }

            Spacer(minLength: AppSpacing.s)

            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(Color(hex: 0xFB923C))
                Text("\(viewModel.streakDays) 天")
                    .font(AppFont.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.label)
            }
            .padding(.horizontal, 14)
            .frame(height: 36)
            .glassSurface(cornerRadius: 18, shadow: false)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("連續 \(viewModel.streakDays) 天")
        }
    }

    // MARK: - 等級卡

    private var levelCard: some View {
        HStack(spacing: AppSpacing.m + 2) {
            ProgressRing(progress: growthProgress.fraction, lineWidth: 6, label: "\(growthProgress.level)")
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text("等級 \(growthProgress.level)")
                    .font(AppFont.headline)
                    .foregroundStyle(AppTheme.label)
                Text("再 \(growthProgress.xpToNextLevel) XP 升級，統整和任務都會加經驗")
                    .font(AppFont.footnote)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Text("\(Int(growthProgress.fraction * 100))%")
                .font(AppFont.footnote.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.accent)
        }
        .padding(.horizontal, AppSpacing.l)
        .frame(height: 72)
        .glassSurface(cornerRadius: AppRadius.card)
        .accessibilityElement(children: .combine)
    }

    // MARK: - 吉祥物對話泡泡

    private var mascotBubble: some View {
        Button { onSelectTab(.chat) } label: {
            Text(bubbleText)
                .font(AppFont.footnote.weight(.medium))
                .foregroundStyle(AppTheme.label)
                .padding(.horizontal, AppSpacing.m)
                .padding(.vertical, AppSpacing.s)
                .background {
                    UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 4, bottomTrailingRadius: 16, topTrailingRadius: 16, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 4, bottomTrailingRadius: 16, topTrailingRadius: 16, style: .continuous)
                                .fill(Color(light: 0xFFFFFF, dark: 0x24203C, lightAlpha: 0.5, darkAlpha: 0.45))
                        )
                }
                .frame(minHeight: AppSpacing.minTouch)
        }
        .buttonStyle(PressableButtonStyle(scale: 0.94))
        .accessibilityHint("前往聊天")
    }

    private var bubbleText: String {
        if !isHatched { return "陪我聊聊，我就會孵化喔" }
        return isNight ? "睡前想聊聊嗎？" : "今天過得怎麼樣？"
    }

    // MARK: - 今日小目標

    private var todayStrip: some View {
        let completion = tasksViewModel.dailyCompletion
        return HStack(spacing: AppSpacing.s) {
            todayTile(title: "心情打卡",
                      detail: tasksViewModel.hasCheckedInToday ? "已打卡" : "去打卡",
                      highlight: !tasksViewModel.hasCheckedInToday,
                      tab: .tasks) {
                let mood = tasksViewModel.todayCheckinMood ?? .happy
                Image(systemName: tasksViewModel.hasCheckedInToday ? mood.systemImageName : "face.smiling")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(mood.tint)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(mood.tint.opacity(0.15)))
            }
            todayTile(title: "每日任務",
                      detail: completion.total > 0 ? "\(completion.done) / \(completion.total) 完成" : "載入中",
                      highlight: false,
                      tab: .tasks) {
                ProgressRing(progress: Double(completion.done) / Double(max(completion.total, 1)), lineWidth: 4)
                    .frame(width: 26, height: 26)
            }
            todayTile(title: "上次統整",
                      detail: viewModel.lastSummaryText,
                      highlight: false,
                      tab: .history) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.tertiary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(AppTheme.tertiary.opacity(0.14)))
            }
        }
    }

    private func todayTile<Icon: View>(
        title: String,
        detail: String,
        highlight: Bool,
        tab: AppTab,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        Button { onSelectTab(tab) } label: {
            VStack(alignment: .leading, spacing: AppSpacing.s) {
                icon()
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(AppFont.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.label)
                    Text(detail)
                        .font(.caption.weight(highlight ? .semibold : .regular))
                        .foregroundStyle(highlight ? AppTheme.accent : AppTheme.secondaryLabel)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.m)
            .glassSurface(cornerRadius: 20, shadow: false)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.96))
        .accessibilityElement(children: .combine)
    }

    #if DEBUG
    private var testSheetContent: some View {
        NavigationStack {
            VStack {
                HomeTestControlPanel(
                    isHatched: Binding(
                        get: { isHatched },
                        set: { _ in }
                    ),
                    weather: $viewModel.weather,
                    mascotMood: $viewModel.mascotMood,
                    timeOfDay: $viewModel.timeOfDay,
                    onSimulateIslandGrowth: {
                        islandGrowth.debugSimulateExpansion()
                    }
                )
                .padding()

                Spacer()
            }
            .navigationTitle("狀態預覽")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showTestSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
    }
    #endif
}

// MARK: - 夜晚星點（靜態，只畫一次）

private struct StaticStarField: View {
    var body: some View {
        Canvas { context, size in
            for index in 0..<36 {
                let x = CGFloat((index * 73 + 11) % max(Int(size.width), 1))
                let y = CGFloat((index * 47 + 7) % max(Int(size.height * 0.55), 1))
                let radius = CGFloat((index % 3) + 1) * 0.8
                let opacity = Double((index % 5) + 3) / 9.0
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: radius, height: radius)),
                    with: .color(.white.opacity(opacity))
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview("首頁 — 未孵化") {
    HomeView(tasksViewModel: TasksViewModel())
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
        .environment(IslandDecorationPlacementStore())
}

#Preview("首頁 — 已孵化雨天") {
    struct PreviewHatched: View {
        var body: some View {
            HomeView(tasksViewModel: TasksViewModel())
                .environment(SessionManager())
                .environment(IslandGrowthCoordinator())
                .environment(IslandDecorationPlacementStore())
        }
    }
    return PreviewHatched()
}
