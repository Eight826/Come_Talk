//
//  UserRepository.swift
//  Come_Talk
//

import FirebaseFirestore
import Foundation

struct UserRepository {
    private let db = Firestore.firestore()

    private func userDocument(userId: String) -> DocumentReference {
        db.collection("users").document(userId)
    }

    func createRegistrationProfile(
        userId: String,
        email: String,
        input: RegistrationProfileInput
    ) async throws {
        let profile = UserProfile(
            email: email,
            displayName: input.displayName,
            age: input.age,
            gender: input.gender.rawValue,
            reasonForUse: input.reasonForUse,
            authProvider: AuthProvider.email.rawValue
        )
        try await userDocument(userId: userId).setData(profile.firestoreData())
    }

    func createOrUpdateProfile(userId: String, email: String, displayName: String?) async throws {
        let ref = userDocument(userId: userId)
        let snapshot = try await ref.getDocument()

        if snapshot.exists {
            var updates: [String: Any] = [
                "email": email,
                "updatedAt": Timestamp(date: Date()),
            ]
            if let displayName, !displayName.isEmpty {
                updates["displayName"] = displayName
            }
            try await ref.updateData(updates)
        } else {
            let profile = UserProfile(
                email: email,
                displayName: displayName?.isEmpty == true ? nil : displayName,
                authProvider: AuthProvider.email.rawValue
            )
            try await ref.setData(profile.firestoreData())
        }
    }

    func fetchProfile(userId: String) async throws -> UserProfile? {
        let snapshot = try await userDocument(userId: userId).getDocument()
        return UserProfile(document: snapshot)
    }

    func isProfileComplete(userId: String) async throws -> Bool {
        guard let profile = try await fetchProfile(userId: userId) else { return false }
        return profile.isComplete
    }

    func ensureOAuthProfile(
        userId: String,
        email: String,
        displayName: String?,
        photoURL: String?,
        provider: AuthProvider
    ) async throws {
        let ref = userDocument(userId: userId)
        let snapshot = try await ref.getDocument()

        if snapshot.exists {
            var updates: [String: Any] = [
                "email": email,
                "updatedAt": Timestamp(date: Date()),
                "authProvider": provider.rawValue,
            ]
            if let displayName, !displayName.isEmpty {
                updates["displayName"] = displayName
            }
            if let photoURL, !photoURL.isEmpty {
                updates["photoURL"] = photoURL
            }
            try await ref.updateData(updates)
        } else {
            let profile = UserProfile(
                email: email,
                displayName: displayName?.isEmpty == true ? nil : displayName,
                photoURL: photoURL,
                authProvider: provider.rawValue
            )
            try await ref.setData(profile.firestoreData())
            UsageStatsRepository().record(.newUsers)
        }
    }

    func completeProfile(
        userId: String,
        input: RegistrationProfileInput
    ) async throws {
        let updates: [String: Any] = [
            "displayName": input.displayName,
            "age": input.age,
            "gender": input.gender.rawValue,
            "reasonForUse": input.reasonForUse,
            "updatedAt": Timestamp(date: Date()),
        ]
        try await userDocument(userId: userId).updateData(updates)
    }

    func touchLastLogin(userId: String) async throws {
        try await userDocument(userId: userId).updateData([
            "updatedAt": Timestamp(date: Date()),
        ])
    }

    /// 登入時若尚無 Firestore 使用者文件則建立，否則更新最後登入時間。
    func ensureProfileExists(userId: String, email: String) async throws {
        let ref = userDocument(userId: userId)
        let snapshot = try await ref.getDocument()
        if snapshot.exists {
            try await touchLastLogin(userId: userId)
        } else {
            let profile = UserProfile(
                email: email,
                authProvider: AuthProvider.email.rawValue
            )
            try await ref.setData(profile.firestoreData())
            UsageStatsRepository().record(.newUsers)
        }
    }
}
