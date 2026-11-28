//
//  HomeView.swift
//  Come_Talk
//
//  前端：首頁主畫面 — 標題、成長卡、情緒島、裝飾物欄。
//

import SwiftUI

/// 首頁 — 心理健康 App 的情緒動態島入口
struct HomeView: View {
    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth
    @Environment(IslandDecorationPlacementStore.self) private var decorationStore

    @State private var viewModel = HomeViewModel()
    #if DEBUG
    @State private var showTestSheet = false
    #endif

    private var environment: HomeEnvironment {
        HomeEnvironment(weather: viewModel.weather, timeOfDay: viewModel.timeOfDay)
    }

    private var isHatched: Bool {
        islandGrowth.isHatched || islandGrowth.pendingMerge != nil
    }

    private var growthProgress: IslandGrowthProgress {
        islandGrowth.growthProgress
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
            HomeBackgroundView(
                environment: environment,
                useDreamyStyle: !isHatched
            )

            if isHatched {
                WeatherOverlayView(weather: viewModel.weather, timeOfDay: viewModel.timeOfDay)
            }

            VStack(spacing: 10) {
                headerRow
                    .padding(.horizontal, 22)
                    .padding(.top, 6)

                HomeGrowthProgressCard(progress: growthProgress)
                    .padding(.horizontal, 22)
                    #if DEBUG
                    .onLongPressGesture {
                        showTestSheet = true
                    }
                    #endif

                EmotionIslandView(
                    isHatched: isHatched,
                    mascotMood: viewModel.mascotMood
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 16)

                if isHatched {
                    HomeDecorationInventoryBar(
                        inventory: decorationInventory,
                        selectedKind: $decorationStore.selectedKind
                    )
                }
            }
            .padding(.bottom, 4)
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

    private var headerRow: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(viewModel.islandTitle)
                .font(.title2.weight(.bold))
                .foregroundStyle(AppTheme.onSurface)
                .lineLimit(1)

            Spacer(minLength: 8)

            streakBadge
        }
    }

    private var streakBadge: some View {
        HStack(spacing: 6) {
            Text("🔥")
                .font(.caption)
            Text("\(viewModel.streakDays) 天")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.onSurface)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background {
            Capsule()
                .fill(AppTheme.surfaceContainerLowest)
                .shadow(color: AppTheme.primary.opacity(0.06), radius: 10, y: 4)
        }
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
