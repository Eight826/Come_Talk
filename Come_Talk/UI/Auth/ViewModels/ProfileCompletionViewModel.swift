//
//  ProfileCompletionViewModel.swift
//  Come_Talk
//

import Foundation

@MainActor
@Observable
final class ProfileCompletionViewModel {
    var displayName = ""
    var selectedAge = 25
    var selectedGender: GenderOption?
    var selectedReason: ReasonForUseOption?
    var reasonOtherText = ""

    private(set) var isLoading = false
    var errorMessage: String?

    private let authService = AuthService()
    private let userRepository = UserRepository()
    private let userId: String

    init(userId: String) {
        self.userId = userId
    }

    func submit() async -> Bool {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            let profileInput = try authService.validateProfileRegistration(
                displayName: displayName,
                age: selectedAge,
                gender: selectedGender,
                reason: selectedReason,
                reasonOtherText: reasonOtherText
            )
            try await userRepository.completeProfile(
                userId: userId,
                input: profileInput
            )
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
            return false
        }
    }
}
