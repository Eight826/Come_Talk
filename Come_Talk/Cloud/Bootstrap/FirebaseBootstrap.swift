//
//  FirebaseBootstrap.swift
//  Come_Talk
//
//  確保 Firebase 在 SwiftUI 建立任何 AI 服務前完成初始化。
//

import FirebaseAppCheck
import FirebaseCore
import Foundation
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

    /// Google 登入可用：GoogleService-Info.plist 有 CLIENT_ID，且 Info.plist 已註冊 REVERSED_CLIENT_ID 這個 URL scheme
    /// （建置時由「Register Google URL Scheme」腳本從 GoogleService-Info.plist 寫入，值不進 Git）。
    /// 少了 URL scheme 時 GoogleSignIn SDK 會直接丟例外讓 App 閃退，所以先檢查。
    private(set) static var isGoogleSignInReady = false

    private static func configureGoogleSignIn() {
        guard let clientID = FirebaseApp.app()?.options.clientID, !clientID.isEmpty else { return }
        let reversed = clientID.split(separator: ".").reversed().joined(separator: ".")
        let urlTypes = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        let schemes = urlTypes.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        guard schemes.contains(reversed) else { return }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        isGoogleSignInReady = true
    }
}
