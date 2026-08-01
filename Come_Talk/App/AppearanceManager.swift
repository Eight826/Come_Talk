//
//  AppearanceManager.swift
//  Come_Talk
//

import SwiftUI

@MainActor
@Observable
final class AppearanceManager {
    private static let storageKey = "appAppearanceMode"

    var mode: AppAppearanceMode {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: Self.storageKey)
        }
    }

    var preferredColorScheme: ColorScheme? {
        mode.colorScheme
    }

    init() {
        if let raw = UserDefaults.standard.string(forKey: Self.storageKey),
           let stored = AppAppearanceMode(rawValue: raw) {
            mode = stored
        } else {
            mode = .light
        }
    }
}
