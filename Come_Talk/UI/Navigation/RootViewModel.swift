//
//  RootViewModel.swift
//  Come_Talk
//

import Foundation

@MainActor
@Observable
final class RootViewModel {
    enum ProfileGateState: Equatable {
        case loading
        case incomplete
        case complete
    }

    private(set) var gateState: ProfileGateState = .loading

    private let userRepository = UserRepository()

    func refreshProfileGate(isAuthenticated: Bool, userId: String?) async {
        guard isAuthenticated, let userId else {
            gateState = .loading
            return
        }

        gateState = .loading

        do {
            let isComplete = try await userRepository.isProfileComplete(userId: userId)
            gateState = isComplete ? .complete : .incomplete
        } catch {
            gateState = .incomplete
        }
    }
}
