//
//  RootView.swift
//  Come_Talk
//

import SwiftUI

struct RootView: View {
    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth
    @Environment(IslandDecorationPlacementStore.self) private var decorationStore

    @State private var viewModel = RootViewModel()
    /// App 啟動時先顯示啟動畫面，確認登入與個人資料狀態後淡出
    @State private var showsSplash = true
    @State private var launchDate = Date()

    var body: some View {
        ZStack {
            content
            if showsSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: showsSplash)
        .task(id: session.userId) {
            await refreshProfileGate()
            await hideSplashIfNeeded()
            await islandGrowth.loadFromHistory(userId: session.userId)
            await decorationStore.load(userId: session.userId)
        }
    }

    private var content: some View {
        Group {
            if !session.isAuthenticated {
                AuthContainerView()
            } else {
                switch viewModel.gateState {
                case .loading:
                    PreparingView()
                        .transition(.opacity)
                case .incomplete:
                    if let userId = session.userId {
                        ProfileCompletionView(userId: userId) {
                            Task { await refreshProfileGate() }
                        }
                    }
                case .complete:
                    MainTabView()
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: session.isAuthenticated)
        .animation(.easeInOut(duration: 0.35), value: viewModel.gateState)
    }

    /// 至少顯示 0.9 秒，避免啟動畫面一閃而過
    private func hideSplashIfNeeded() async {
        guard showsSplash else { return }
        let remaining = 0.9 - Date().timeIntervalSince(launchDate)
        if remaining > 0 {
            try? await Task.sleep(for: .seconds(remaining))
        }
        showsSplash = false
    }

    private func refreshProfileGate() async {
        await viewModel.refreshProfileGate(
            isAuthenticated: session.isAuthenticated,
            userId: session.userId
        )
    }
}

#Preview {
    RootView()
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
        .environment(IslandDecorationPlacementStore())
}
