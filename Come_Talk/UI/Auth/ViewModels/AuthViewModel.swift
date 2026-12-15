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

    private(set) var isLoading = false
    var errorMessage: String?
    /// 一般提示（例如重設密碼信已寄出）
    var infoMessage: String?

    private let authService = AuthService()
    private let userRepository = UserRepository()
    private let signInApple = SignInApple()

    func switchMode(to newMode: AuthMode) {
        mode = newMode
        errorMessage = nil
        infoMessage = nil
        password = ""
        confirmPassword = ""
    }

    /// 密碼強度 0...3（只作為畫面提示）
    var passwordStrength: Int {
        guard password.count >= 6 else { return password.isEmpty ? 0 : 1 }
        var score = 1
        if password.count >= 10 { score += 1 }
        let hasLetter = password.contains { $0.isLetter }
        let hasNumber = password.contains { $0.isNumber }
        let hasSymbol = password.contains { !$0.isLetter && !$0.isNumber }
        if hasLetter && hasNumber && (hasSymbol || password.count >= 12) { score += 1 }
        return min(score, 3)
    }

    func sendPasswordReset() async {
        errorMessage = nil
        infoMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await authService.sendPasswordReset(email: email)
            infoMessage = "重設密碼信已寄到你的信箱。"
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    func submit() async {
        errorMessage = nil
        infoMessage = nil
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
                // 註冊只需 Email 與密碼；暱稱、年紀等由登入後的「完成個人資料」填寫
                try authService.validateRegistration(
                    email: email,
                    password: password,
                    confirmPassword: confirmPassword
                )
                let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                let user = try await authService.signUp(email: trimmedEmail, password: password)
                try await userRepository.ensureProfileExists(
                    userId: user.uid,
                    email: trimmedEmail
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
            if nsError.domain == ASAuthorizationError.errorDomain {
                // 1000（unknown）最常見的原因是裝置沒登入 Apple 帳號；其餘系統錯誤也不直接秀英文錯誤碼
                errorMessage = nsError.code == ASAuthorizationError.unknown.rawValue
                    ? "Apple 登入未完成，請確認這台裝置已在「設定」登入 Apple 帳號。"
                    : "Apple 登入失敗，請再試一次。"
                return
            }
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }
}
