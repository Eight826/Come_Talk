//
//  SessionManager.swift
//  Come_Talk
//

import FirebaseAuth
import Foundation

@MainActor
@Observable
final class SessionManager {
    private(set) var currentUser: User?
    private var authListenerHandle: AuthStateDidChangeListenerHandle?

    var isAuthenticated: Bool {
        currentUser != nil
    }

    var userId: String? {
        currentUser?.uid
    }

    init() {
        FirebaseBootstrap.configureIfNeeded()
        currentUser = Auth.auth().currentUser
        authListenerHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
            }
        }
    }

}
