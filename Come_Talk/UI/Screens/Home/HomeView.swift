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
    /// 點「今天想聊聊嗎？」時切到聊天
    var onStartChat: () -> Void = {}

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

                growthCard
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

                if isHatched {
                    HomeDecorationInventoryBar(
                        inventory: decorationInventory,
                        selectedKind: $decorationStore.selectedKind,
                        isActive: isActive
                    )
                }

                if decorationStore.selectedKind == nil {
                    chatPrompt
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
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

    // MARK: - 成長卡

    private var growthCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("等級 \(growthProgress.level)")
                    .font(AppFont.headline)
                    .foregroundStyle(AppTheme.label)
                Spacer(minLength: AppSpacing.s)
                Text("再 \(growthProgress.xpToNextLevel) XP 升級")
                    .font(AppFont.footnote.monospacedDigit())
                    .foregroundStyle(AppTheme.secondaryLabel)
            }
            GradientProgressBar(progress: growthProgress.fraction)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .glassSurface(cornerRadius: AppRadius.card)
        .accessibilityElement(children: .combine)
    }

    // MARK: - 聊天入口

    private var chatPrompt: some View {
        Button(action: onStartChat) {
            HStack(spacing: AppSpacing.m) {
                CompanionAvatarView(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isNight ? "睡前想聊聊嗎？" : "今天想聊聊嗎？")
                        .font(AppFont.headline)
                        .foregroundStyle(AppTheme.label)
                    Text(isNight ? "把今天放下，再好好休息" : "\(AppTheme.assistantName) 在這裡，慢慢說就好")
                        .font(AppFont.footnote)
                        .foregroundStyle(AppTheme.secondaryLabel)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.secondaryLabel)
            }
            .padding(.horizontal, AppSpacing.l)
            .padding(.vertical, 14)
            .glassSurface(cornerRadius: AppRadius.card)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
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
    HomeView()
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
        .environment(IslandDecorationPlacementStore())
}

#Preview("首頁 — 已孵化雨天") {
    struct PreviewHatched: View {
        var body: some View {
            HomeView()
                .environment(SessionManager())
                .environment(IslandGrowthCoordinator())
                .environment(IslandDecorationPlacementStore())
        }
    }
    return PreviewHatched()
}
