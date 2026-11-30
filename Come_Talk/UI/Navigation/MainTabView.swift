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
    /// 任務資料由首頁與任務頁共用（只開一組 Firestore 監聽）
    @State private var tasksViewModel = TasksViewModel()

    // 教學導覽
    @State private var tutorial = TutorialCenter()
    @State private var activeTutorial: TutorialPage?
    @State private var tutorialIndex = 0
    @State private var showWelcome = false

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
        .overlayPreferenceValue(TutorialAnchorKey.self) { anchors in
            if let page = activeTutorial {
                TutorialOverlay(
                    steps: page.steps,
                    anchors: anchors,
                    index: $tutorialIndex,
                    onFinish: { finishTutorial(page) }
                )
            }
        }
        .animation(AppMotion.standard, value: selectedTab)
        .animation(AppMotion.standard, value: activeTutorial)
        .sheet(isPresented: $showWelcome) {
            TutorialWelcomeSheet(
                onStart: {
                    tutorial.markWelcomeSeen()
                    showWelcome = false
                    Task { await startTutorialIfNeeded(for: .home, delay: .milliseconds(600)) }
                },
                onLater: {
                    tutorial.markWelcomeSeen()
                    tutorial.markSeen(.home)
                    showWelcome = false
                }
            )
        }
        .task { await startTutorialIfNeeded(for: selectedTab) }
        .onAppear {
            if let userId = session.userId { tasksViewModel.start(userId: userId) }
        }
        .onChange(of: session.userId) { _, newValue in
            tasksViewModel.stop()
            if let newValue { tasksViewModel.start(userId: newValue) }
        }
        .onDisappear { tasksViewModel.stop() }
        .onChange(of: selectedTab) { previous, current in
            visitedTabs.insert(current)
            Task { await startTutorialIfNeeded(for: current) }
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
            HomeView(isActive: isActive, tasksViewModel: tasksViewModel) { selectedTab = $0 }
        case .tasks:
            TasksView(isActive: isActive, onStartChat: { selectedTab = .chat }, viewModel: tasksViewModel)
        case .history:
            HistoryView(isActive: isActive)
        case .profile:
            ProfileView(isActive: isActive) {
                // 重新觀看教學：全部重置，回首頁從歡迎頁開始
                tutorial.resetAll()
                selectedTab = .home
                Task { await startTutorialIfNeeded(for: .home) }
            }
        case .chat:
            EmptyView()
        }
    }

    // MARK: - 教學導覽

    /// 第一次進入某頁時開始導覽（首頁先顯示歡迎頁）
    private func startTutorialIfNeeded(for tab: AppTab, delay: Duration = .milliseconds(700)) async {
        guard activeTutorial == nil, !showWelcome else { return }
        let page = TutorialPage(tab: tab)
        if page == .home && !tutorial.hasSeenWelcome {
            try? await Task.sleep(for: .milliseconds(500))
            guard selectedTab == tab, activeTutorial == nil else { return }
            showWelcome = true
            return
        }
        guard !tutorial.hasSeen(page) else { return }
        // 等畫面與資料就位（聊天要等讀完歷史）
        try? await Task.sleep(for: page == .chat ? .milliseconds(1500) : delay)
        guard selectedTab == tab, activeTutorial == nil, !showWelcome else { return }
        tutorialIndex = 0
        activeTutorial = page
    }

    private func finishTutorial(_ page: TutorialPage) {
        tutorial.markSeen(page)
        activeTutorial = nil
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
