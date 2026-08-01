//
//  FirebaseBootstrap.swift
//  Come_Talk
//
//  確保 Firebase 在 SwiftUI 建立任何 AI 服務前完成初始化。
//

import FirebaseAppCheck
import FirebaseCore

enum FirebaseBootstrap {
    private static var didConfigure = false

    static func configureIfNeeded() {
        guard !didConfigure, FirebaseApp.app() == nil else { return }
        AppCheck.setAppCheckProviderFactory(ComeTalkAppCheckProviderFactory())
        FirebaseApp.configure()
        // Google Sign-In：待啟用 OAuth 後再呼叫 configureGoogleSignIn()
        didConfigure = true
    }

    static var isConfigured: Bool {
        FirebaseApp.app() != nil
    }
}
