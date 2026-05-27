//
//  AuthViewModel.swift
//  Come_Talk
//

import AuthenticationServices
import FirebaseAuth
import Foundation
import UIKit

enum AuthMode {
    case login
    case register
}

@MainActor
@Observable
final class AuthViewModel {
    var mode: AuthMode = .login

    var email = ""
    var password = ""
    var confirmPassword = ""
    var displayName = ""
    var selectedAge = 25
    var selectedGender: GenderOption?
    var selectedReason: ReasonForUseOption?
    var reasonOtherText = ""

    private(set) var isLoading = false
    var errorMessage: String?

    private let authService = AuthService()
    private let userRepository = UserRepository()
    private let signInApple = SignInApple()

    func switchMode(to newMode: AuthMode) {
        mode = newMode
        errorMessage = nil
        password = ""
        confirmPassword = ""
        if newMode == .login {
            selectedAge = 25
            selectedGender = nil
            selectedReason = nil
            reasonOtherText = ""
        }
    }

    func submit() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            switch mode {
            case .login:
                let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                let user = try await authService.signIn(email: trimmedEmail, password: password)
                try await userRepository.ensureProfileExists(
                    userId: user.uid,
                    email: user.email ?? trimmedEmail
                )
            case .register:
                let profileInput = try authService.validateProfileRegistration(
                    displayName: displayName,
                    age: selectedAge,
                    gender: selectedGender,
                    reason: selectedReason,
                    reasonOtherText: reasonOtherText
                )
                try authService.validateRegistration(
                    email: email,
                    password: password,
                    confirmPassword: confirmPassword
                )
                let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                let user = try await authService.signUp(email: trimmedEmail, password: password)
                try await userRepository.createRegistrationProfile(
                    userId: user.uid,
                    email: trimmedEmail,
                    input: profileInput
                )
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    func signInWithGoogle() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            let presenter = UIApplication.shared.topViewController
            let user = try await authService.signInWithGoogle(presenting: presenter)
            try await userRepository.ensureOAuthProfile(
                userId: user.uid,
                email: user.email ?? "",
                displayName: user.displayName,
                photoURL: user.photoURL?.absoluteString,
                provider: .google
            )
        } catch AuthServiceError.oauthCancelled {
            return
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    func signInWithApple() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            let credential = try await signInApple.signIn()
            guard let nonce = signInApple.currentNonceValue() else {
                throw AuthServiceError.missingAppleNonce
            }
            let user = try await authService.signInWithApple(
                credential: credential,
                nonce: nonce
            )

            let resolvedName = [
                credential.fullName?.givenName,
                credential.fullName?.familyName,
            ]
            .compactMap { $0 }
            .joined(separator: " ")
            let displayName = user.displayName ?? (resolvedName.isEmpty ? nil : resolvedName)

            try await userRepository.ensureOAuthProfile(
                userId: user.uid,
                email: user.email ?? "",
                displayName: displayName,
                photoURL: user.photoURL?.absoluteString,
                provider: .apple
            )
        } catch AuthServiceError.oauthCancelled {
            return
        } catch {
            let nsError = error as NSError
            if nsError.domain == ASAuthorizationError.errorDomain,
               nsError.code == ASAuthorizationError.canceled.rawValue {
                return
            }
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }
}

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
