//
//  FirebaseBootstrap.swift
//  Come_Talk
//
//  確保 Firebase 在 SwiftUI 建立任何 AI 服務前完成初始化。
//

import FirebaseAppCheck
import FirebaseCore
import GoogleSignIn

enum FirebaseBootstrap {
    private static var didConfigure = false

    static func configureIfNeeded() {
        guard !didConfigure, FirebaseApp.app() == nil else { return }
        AppCheck.setAppCheckProviderFactory(ComeTalkAppCheckProviderFactory())
        FirebaseApp.configure()
        configureGoogleSignIn()
        didConfigure = true
    }

    static var isConfigured: Bool {
        FirebaseApp.app() != nil
    }

    private static func configureGoogleSignIn() {
        guard let clientID = FirebaseApp.app()?.options.clientID else { return }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
    }
}
