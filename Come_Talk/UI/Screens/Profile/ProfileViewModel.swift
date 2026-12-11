//
//  ProfileViewModel.swift
//  Come_Talk
//

import FirebaseAuth
import Foundation

@MainActor
@Observable
final class ProfileViewModel {
    var profile: UserProfile?
    private(set) var isLoading = true
    var errorMessage: String?
    private(set) var isSigningOut = false

    private let userRepository = UserRepository()
    private let authService = AuthService()

    func loadProfile(userId: String?, currentUser: User?) async {
        guard let userId else {
            isLoading = false
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            profile = try await userRepository.fetchProfile(userId: userId)
            if profile == nil, let email = currentUser?.email {
                profile = UserProfile(email: email)
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    func signOut() {
        isSigningOut = true
        errorMessage = nil
        defer { isSigningOut = false }

        do {
            try authService.signOut()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    var displayNameText: String {
        if let name = profile?.displayName, !name.isEmpty { return name }
        return "尚未設定"
    }

    var ageText: String {
        if let age = profile?.age { return "\(age) 歲" }
        return "尚未設定"
    }

    var genderText: String {
        if let label = profile?.genderLabel { return label }
        return "尚未設定"
    }

    var reasonText: String {
        if let reason = profile?.reasonForUse, !reason.isEmpty {
            // 舊資料或種子資料可能存選項代碼（例如 counselingNeed），轉成顯示文字
            return ReasonForUseOption(rawValue: reason)?.label ?? reason
        }
        return "尚未設定"
    }

    func emailText(currentUser: User?) -> String {
        profile?.email ?? currentUser?.email ?? "—"
    }

    func photoURL(currentUser: User?) -> String? {
        profile?.photoURL ?? currentUser?.photoURL?.absoluteString
    }
}
