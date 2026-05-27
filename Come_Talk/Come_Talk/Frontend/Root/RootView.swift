//
//  RootView.swift
//  Come_Talk
//

import SwiftUI

private enum ProfileGateState: Equatable {
    case loading
    case incomplete
    case complete
}

struct RootView: View {
    @Environment(SessionManager.self) private var session

    @State private var profileGateState: ProfileGateState = .loading

    private let userRepository = UserRepository()

    var body: some View {
        Group {
            if !session.isAuthenticated {
                AuthContainerView()
            } else {
                switch profileGateState {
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
        .animation(.easeInOut(duration: 0.25), value: profileGateState)
        .task(id: session.userId) {
            await refreshProfileGate()
        }
    }

    private func refreshProfileGate() async {
        guard session.isAuthenticated, let userId = session.userId else {
            profileGateState = .loading
            return
        }

        profileGateState = .loading

        do {
            let isComplete = try await userRepository.isProfileComplete(userId: userId)
            profileGateState = isComplete ? .complete : .incomplete
        } catch {
            profileGateState = .incomplete
        }
    }
}

#Preview {
    RootView()
        .environment(SessionManager())
}
