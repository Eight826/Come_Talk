//
//  HomeView.swift
//  Come_Talk
//
//  前端：首頁主畫面 — 情緒動態島、背景、天氣。
//

import SwiftUI

/// 首頁 — 心理健康 App 的情緒動態島入口
struct HomeView: View {
    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth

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

    var body: some View {
        @Bindable var viewModel = viewModel

        ZStack {
            HomeBackgroundView(
                environment: environment,
                useDreamyStyle: !isHatched
            )

            if isHatched {
                WeatherOverlayView(weather: viewModel.weather, timeOfDay: viewModel.timeOfDay)
            }

            VStack(spacing: 0) {
                header
                    .padding(.top, 68)

                Spacer(minLength: 16)

                EmotionIslandView(
                    isHatched: isHatched,
                    mascotMood: viewModel.mascotMood
                )
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .offset(y: -36)

                Spacer(minLength: 16)
                    .frame(maxHeight: 88)
            }
        }
        #if DEBUG
        .sheet(isPresented: $showTestSheet) {
            testSheetContent
        }
        #endif
        .onAppear {
            islandGrowth.playMergeAnimationIfNeeded()
            viewModel.mascotMood = islandGrowth.mascotMood
        }
        .onChange(of: islandGrowth.mascotMood) { _, mood in
            viewModel.mascotMood = mood
        }
    }

    private var header: some View {
        Text("THE WEIGHTLESS SANCTUARY")
            .font(.caption.weight(.heavy))
            .tracking(AppTheme.headerTracking)
            .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.35))
            .textCase(.uppercase)
            #if DEBUG
            .onLongPressGesture {
                showTestSheet = true
            }
            #endif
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
}

#Preview("首頁 — 已孵化雨天") {
    struct PreviewHatched: View {
        var body: some View {
            HomeView()
                .environment(SessionManager())
                .environment(IslandGrowthCoordinator())
        }
    }
    return PreviewHatched()
}
