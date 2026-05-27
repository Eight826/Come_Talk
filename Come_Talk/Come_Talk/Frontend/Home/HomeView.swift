//
//  HomeView.swift
//  Come_Talk
//
//  前端：首頁主畫面 — 情緒動態島、背景、天氣、測試面板。
//

import SwiftUI

/// 首頁 — 心理健康 App 的情緒動態島入口
struct HomeView: View {
    @Environment(SessionManager.self) private var session

    @State private var viewModel = HomeViewModel()
    @State private var showTestSheet = false

    private var environment: HomeEnvironment {
        HomeEnvironment(weather: viewModel.weather, timeOfDay: viewModel.timeOfDay)
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        ZStack {
            HomeBackgroundView(
                environment: environment,
                useDreamyStyle: !viewModel.isHatched
            )

            if viewModel.isHatched {
                WeatherOverlayView(weather: viewModel.weather, timeOfDay: viewModel.timeOfDay)
            }

            VStack(spacing: 0) {
                header
                    .padding(.top, 68)

                Spacer(minLength: 16)

                EmotionIslandView(
                    isHatched: viewModel.isHatched,
                    mascotMood: viewModel.mascotMood
                )
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .offset(y: -36)

                Spacer(minLength: 16)
                    .frame(maxHeight: 88)
            }
            // MARK: - Dev only（上線前移除）
            .overlay(alignment: .top) {
                HomeTestControlPanel(
                    isHatched: $viewModel.isHatched,
                    weather: $viewModel.weather,
                    mascotMood: $viewModel.mascotMood,
                    timeOfDay: $viewModel.timeOfDay
                )
                .padding(.top, 56)
            }
        }
        .sheet(isPresented: $showTestSheet) {
            testSheetContent
        }
        .task(id: session.userId) {
            await viewModel.refreshMascotState(userId: session.userId)
        }
        .onAppear {
            Task {
                await viewModel.refreshMascotState(userId: session.userId)
            }
        }
        .onChange(of: viewModel.isHatched) { _, hatched in
            if hatched {
                viewModel.mascotMood = .normal
            }
        }
    }

    private var header: some View {
        Text("THE WEIGHTLESS SANCTUARY")
            .font(.caption.weight(.heavy))
            .tracking(AppTheme.headerTracking)
            .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.35))
            .textCase(.uppercase)
            .onLongPressGesture {
                showTestSheet = true
            }
    }

    private var testSheetContent: some View {
        NavigationStack {
            VStack {
                HomeTestControlPanel(
                    isHatched: $viewModel.isHatched,
                    weather: $viewModel.weather,
                    mascotMood: $viewModel.mascotMood,
                    timeOfDay: $viewModel.timeOfDay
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
}

#Preview("首頁 — 未孵化") {
    HomeView()
        .environment(SessionManager())
}

#Preview("首頁 — 已孵化雨天") {
    struct PreviewHatched: View {
        var body: some View {
            HomeView()
                .environment(SessionManager())
        }
    }
    return PreviewHatched()
}
