//
//  MainTabView.swift
//  Come_Talk
//
//  App 根容器 — 三分頁切換與共用底部導覽列。
//

import SwiftUI

struct MainTabView: View {
    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth

    @State private var selectedTab: AppTab = .home
    @State private var showChat = false

    var body: some View {
        tabContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom) {
                TabBarView(
                    selectedTab: $selectedTab,
                    onChatTapped: { showChat = true }
                )
                .offset(y: 16)
                .padding(.bottom, 24)
            }
            .fullScreenCover(isPresented: $showChat) {
                if let userId = session.userId {
                    ChatView(userId: userId) { didCompleteSummary in
                        if didCompleteSummary {
                            selectedTab = .home
                        }
                        showChat = false
                    }
                }
            }
            .onChange(of: showChat) { _, isShowing in
                if !isShowing {
                    islandGrowth.playMergeAnimationIfNeeded()
                }
            }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .home:
            HomeView()
        case .history:
            HistoryView()
        case .profile:
            ProfileView()
        }
    }
}

#Preview {
    MainTabView()
        .environment(SessionManager())
        .environment(IslandGrowthCoordinator())
}
