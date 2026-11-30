//
//  MainTabView.swift
//  Come_Talk
//
//  App 根容器 — 五分頁與浮動導覽列。
//  首頁／任務／歷史／個人第一次開啟後就保留，不會每次切換都重建
//  （3D 島嶼與 Firestore 監聽不必重來）；看不到的分頁會暫停動畫與 3D 渲染。
//  聊天每次進入都是新的對話，所以離開時釋放。
//

import SwiftUI

struct MainTabView: View {
    @Environment(SessionManager.self) private var session
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth

    @State private var selectedTab: AppTab = .home
    @State private var visitedTabs: Set<AppTab> = [.home]

    var body: some View {
        ZStack {
            ForEach(AppTab.persistentTabs, id: \.self) { tab in
                if visitedTabs.contains(tab) {
                    persistentContent(for: tab)
                        .opacity(selectedTab == tab ? 1 : 0)
                        .allowsHitTesting(selectedTab == tab)
                        .accessibilityHidden(selectedTab != tab)
                }
            }

            if selectedTab == .chat {
                chatContent
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if selectedTab != .chat {
                TabBarView(selectedTab: $selectedTab)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(AppMotion.standard, value: selectedTab)
        .onChange(of: selectedTab) { previous, current in
            visitedTabs.insert(current)
            if previous == .chat && current != .chat {
                islandGrowth.playMergeAnimationIfNeeded()
            }
        }
    }

    @ViewBuilder
    private func persistentContent(for tab: AppTab) -> some View {
        let isActive = selectedTab == tab
        switch tab {
        case .home:
            HomeView(isActive: isActive) { selectedTab = .chat }
        case .tasks:
            TasksView(isActive: isActive) { selectedTab = .chat }
        case .history:
            HistoryView(isActive: isActive)
        case .profile:
            ProfileView(isActive: isActive)
        case .chat:
            EmptyView()
        }
    }

    @ViewBuilder
    private var chatContent: some View {
        if let userId = session.userId {
            ChatView(userId: userId) { _ in
                selectedTab = .home
            }
        } else {
            PreparingView()
        }
    }
}

#Preview {
    MainTabView()
        .environment(SessionManager())
        .environment(AppearanceManager())
        .environment(IslandGrowthCoordinator())
        .environment(IslandDecorationPlacementStore())
}
