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
    @State private var islandGrowth: IslandGrowthCoordinator
    @State private var decorationStore: IslandDecorationPlacementStore

    init() {
        FirebaseBootstrap.configureIfNeeded()
        _sessionManager = State(initialValue: SessionManager())
        _appearanceManager = State(initialValue: AppearanceManager())
        _islandGrowth = State(initialValue: IslandGrowthCoordinator())
        _decorationStore = State(initialValue: IslandDecorationPlacementStore())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(sessionManager)
                .environment(appearanceManager)
                .environment(islandGrowth)
                .environment(decorationStore)
                .preferredColorScheme(appearanceManager.preferredColorScheme)
        }
    }
}