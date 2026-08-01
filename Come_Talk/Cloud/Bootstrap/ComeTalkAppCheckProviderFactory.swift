//
//  ComeTalkAppCheckProviderFactory.swift
//  Come_Talk
//
//  App Check：Debug 用 debug provider；Release 用 App Attest。
//

import FirebaseAppCheck
import FirebaseCore

final class ComeTalkAppCheckProviderFactory: NSObject, AppCheckProviderFactory {
    func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
        #if DEBUG
        let provider = AppCheckDebugProvider(app: app)
        if let provider {
            // localDebugToken 在部分 SDK 版本為方法，請用 currentDebugToken()。
            print("Firebase App Check Debug Token: \(provider.currentDebugToken())")
        }
        return provider
        #else
        return AppAttestProvider(app: app)
        #endif
    }
}
