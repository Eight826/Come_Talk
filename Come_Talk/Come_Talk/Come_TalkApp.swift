//
//  Come_TalkApp.swift
//  Come_Talk
//
//  Created by William Peter Lu on 2026/5/21.
//

import SwiftUI

@main
struct Come_TalkApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @State private var sessionManager: SessionManager
    @State private var appearanceManager: AppearanceManager

    init() {
        FirebaseBootstrap.configureIfNeeded()
        _sessionManager = State(initialValue: SessionManager())
        _appearanceManager = State(initialValue: AppearanceManager())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(sessionManager)
                .environment(appearanceManager)
                .preferredColorScheme(appearanceManager.preferredColorScheme)
        }
    }
}