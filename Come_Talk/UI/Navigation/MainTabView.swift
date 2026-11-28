//
//  MainTabView.swift
//  Come_Talk
//
//  App 根容器 — 五分頁切換與共用底部導覽列。
//

import SwiftUI

struct MainTabView: View {
    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth

    @State private var selectedTab: AppTab = .home

    var body: some View {
        tabContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom) {
                if selectedTab != .chat {
                    TabBarView(selectedTab: $selectedTab)
                        .padding(.bottom, 6)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: selectedTab)
            .onChange(of: selectedTab) { previous, current in
                if previous == .chat && current != .chat {
                    islandGrowth.playMergeAnimationIfNeeded()
                }
            }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .home:
            HomeView()
        case .tasks:
            TasksView()
        case .chat:
            if let userId = session.userId {
                ChatView(userId: userId) { _ in
                    selectedTab = .home
                }
            } else {
                ProgressView()
                    .tint(AppTheme.primary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.surface)
            }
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
        .environment(IslandDecorationPlacementStore())
}
