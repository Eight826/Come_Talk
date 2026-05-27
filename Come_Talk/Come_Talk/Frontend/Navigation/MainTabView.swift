//
//  MainTabView.swift
//  Come_Talk
//
//  App 根容器 — 三分頁切換與共用底部導覽列。
//

import SwiftUI

struct MainTabView: View {
    @Environment(SessionManager.self) private var session

    @State private var selectedTab: AppTab = .home
    @State private var showChat = false

    var body: some View {
        tabContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom) {
                HomeBottomBarView(
                    selectedTab: $selectedTab,
                    onChatTapped: { showChat = true }
                )
                .offset(y: 16)
                .padding(.bottom, 24)
            }
            .fullScreenCover(isPresented: $showChat) {
                if let userId = session.userId {
                    ChatView(userId: userId, onDismiss: { showChat = false })
                }
            }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .home:
            HomeView()
        case .records:
            HistoryView()
        case .profile:
            ProfileView()
        }
    }
}

#Preview {
    MainTabView()
}
