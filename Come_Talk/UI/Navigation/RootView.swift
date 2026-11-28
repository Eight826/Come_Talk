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

    var body: some View {
        Group {
            if !session.isAuthenticated {
                AuthContainerView()
            } else {
                switch viewModel.gateState {
                case .loading:
                    ProgressView("載入中…")
                        .tint(AppTheme.primary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(AppTheme.surface)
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
        .animation(.easeInOut(duration: 0.25), value: session.isAuthenticated)
        .animation(.easeInOut(duration: 0.25), value: viewModel.gateState)
        .task(id: session.userId) {
            await refreshProfileGate()
            await islandGrowth.loadFromHistory(userId: session.userId)
            await decorationStore.load(userId: session.userId)
        }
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
