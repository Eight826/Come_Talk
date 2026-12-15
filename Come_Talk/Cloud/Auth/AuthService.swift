//
//  AuthService.swift
//  Come_Talk
//

import AuthenticationServices
import FirebaseAuth
import Foundation
import GoogleSignIn
import UIKit

enum AuthServiceError: LocalizedError {
    case notConfigured
    case invalidEmail
    case weakPassword
    case passwordMismatch
    case missingEmail
    case missingDisplayName
    case invalidAge
    case missingGender
    case missingReasonForUse
    case reasonOtherTooShort
    case missingPresenter
    case oauthCancelled
    case missingGoogleToken
    case missingAppleToken
    case missingAppleNonce
    case googleNotConfigured

    var errorDescription: String? {
        switch self {
        case .notConfigured: "Firebase 尚未初始化。"
        case .invalidEmail: "請輸入有效的 Email。"
        case .weakPassword: "密碼至少需要 6 個字元。"
        case .passwordMismatch: "兩次輸入的密碼不一致。"
        case .missingEmail: "請輸入 Email。"
        case .missingDisplayName: "請輸入暱稱。"
        case .invalidAge: "請輸入有效的年紀（13–120 歲）。"
        case .missingGender: "請選擇性別。"
        case .missingReasonForUse: "請選擇使用原因。"
        case .reasonOtherTooShort: "請填寫其他原因（至少 2 個字元）。"
        case .missingPresenter: "無法顯示登入視窗，請稍後再試。"
        case .oauthCancelled: "已取消登入。"
        case .missingGoogleToken: "Google 登入失敗，請再試一次。"
        case .missingAppleToken: "Apple 登入失敗，請再試一次。"
        case .missingAppleNonce: "Apple 登入驗證失敗，請再試一次。"
        case .googleNotConfigured: "Google 登入尚未設定完成，請改用其他方式登入。"
        }
    }
}

struct AuthService {
    func signIn(email: String, password: String) async throws -> User {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        try validateEmail(trimmedEmail)
        guard password.count >= 6 else { throw AuthServiceError.weakPassword }

        do {
            let result = try await Auth.auth().signIn(withEmail: trimmedEmail, password: password)
            return result.user
        } catch {
            throw mapFirebaseError(error)
        }
    }

    func signUp(email: String, password: String) async throws -> User {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        try validateEmail(trimmedEmail)
        guard password.count >= 6 else { throw AuthServiceError.weakPassword }

        do {
            let result = try await Auth.auth().createUser(withEmail: trimmedEmail, password: password)
            return result.user
        } catch {
            throw mapFirebaseError(error)
        }
    }

    @MainActor
    func signInWithGoogle(presenting: UIViewController?) async throws -> User {
        guard FirebaseBootstrap.isConfigured else { throw AuthServiceError.notConfigured }
        guard FirebaseBootstrap.isGoogleSignInReady else { throw AuthServiceError.googleNotConfigured }
        guard let presenting else { throw AuthServiceError.missingPresenter }

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenting)
            guard let idToken = result.user.idToken?.tokenString else {
                throw AuthServiceError.missingGoogleToken
            }

            let accessToken = result.user.accessToken.tokenString
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: accessToken
            )
            let authResult = try await Auth.auth().signIn(with: credential)
            return authResult.user
        } catch let error as GIDSignInError where error.code == .canceled {
            throw AuthServiceError.oauthCancelled
        } catch {
            throw mapFirebaseError(error)
        }
    }

    func signInWithApple(
        credential: ASAuthorizationAppleIDCredential,
        nonce: String
    ) async throws -> User {
        guard FirebaseBootstrap.isConfigured else { throw AuthServiceError.notConfigured }
        guard let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8) else {
            throw AuthServiceError.missingAppleToken
        }
        guard !nonce.isEmpty else { throw AuthServiceError.missingAppleNonce }

        let firebaseCredential = OAuthProvider.appleCredential(
            withIDToken: idToken,
            rawNonce: nonce,
            fullName: credential.fullName
        )

        do {
            let authResult = try await Auth.auth().signIn(with: firebaseCredential)
            return authResult.user
        } catch {
            throw mapFirebaseError(error)
        }
    }

    /// 寄送重設密碼信（Firebase Auth 內建功能）
    func sendPasswordReset(email: String) async throws {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        try validateEmail(trimmedEmail)
        do {
            try await Auth.auth().sendPasswordReset(withEmail: trimmedEmail)
        } catch {
            throw mapFirebaseError(error)
        }
    }

    func signOut() throws {
        GIDSignIn.sharedInstance.signOut()
        try Auth.auth().signOut()
    }

    func validateRegistration(email: String, password: String, confirmPassword: String) throws {
        try validateEmail(email.trimmingCharacters(in: .whitespacesAndNewlines))
        guard password.count >= 6 else { throw AuthServiceError.weakPassword }
        guard password == confirmPassword else { throw AuthServiceError.passwordMismatch }
    }

    func validateProfileRegistration(
        displayName: String,
        age: Int,
        gender: GenderOption?,
        reason: ReasonForUseOption?,
        reasonOtherText: String
    ) throws -> RegistrationProfileInput {
        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw AuthServiceError.missingDisplayName }

        guard (13...120).contains(age) else {
            throw AuthServiceError.invalidAge
        }

        guard let gender else { throw AuthServiceError.missingGender }

        guard let reason else { throw AuthServiceError.missingReasonForUse }

        let resolvedReason: String
        switch reason {
        case .friendRecommendation, .counselingNeed:
            resolvedReason = reason.label
        case .other:
            let trimmedOther = reasonOtherText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedOther.isEmpty else { throw AuthServiceError.missingReasonForUse }
            guard trimmedOther.count >= 2 else { throw AuthServiceError.reasonOtherTooShort }
            resolvedReason = trimmedOther
        }

        return RegistrationProfileInput(
            displayName: trimmedName,
            age: age,
            gender: gender,
            reasonForUse: resolvedReason
        )
    }

    private func validateEmail(_ email: String) throws {
        guard !email.isEmpty else { throw AuthServiceError.missingEmail }
        let pattern = #"^\S+@\S+\.\S+$"#
        guard email.range(of: pattern, options: .regularExpression) != nil else {
            throw AuthServiceError.invalidEmail
        }
    }

    private func mapFirebaseError(_ error: Error) -> Error {
        let nsError = error as NSError
        if nsError.domain == AuthErrorDomain,
           nsError.code == AuthErrorCode.webContextCancelled.rawValue {
            return AuthServiceError.oauthCancelled
        }

        guard nsError.domain == AuthErrorDomain,
              let code = AuthErrorCode(rawValue: nsError.code) else {
            return error
        }

        let message: String
        switch code {
        case .invalidEmail:
            message = "Email 格式不正確。"
        case .wrongPassword, .invalidCredential:
            message = "Email 或密碼錯誤。"
        case .userNotFound:
            message = "找不到此帳號，請先註冊。"
        case .emailAlreadyInUse:
            message = "此 Email 已被註冊。"
        case .weakPassword:
            message = "密碼強度不足，至少需要 6 個字元。"
        case .networkError:
            message = "網路連線失敗，請稍後再試。"
        case .tooManyRequests:
            message = "嘗試次數過多，請稍後再試。"
        default:
            message = nsError.localizedDescription
        }
        return NSError(domain: "ComeTalkAuth", code: nsError.code, userInfo: [
            NSLocalizedDescriptionKey: message,
        ])
    }
}
