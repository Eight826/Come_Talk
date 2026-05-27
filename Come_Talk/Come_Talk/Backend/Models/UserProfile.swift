//
//  UserProfile.swift
//  Come_Talk
//

import FirebaseFirestore
import Foundation

struct UserProfile: Codable, Equatable {
    let email: String
    var displayName: String?
    var age: Int?
    var gender: String?
    var reasonForUse: String?
    var photoURL: String?
    var authProvider: String?
    let createdAt: Date
    var updatedAt: Date

    init(
        email: String,
        displayName: String? = nil,
        age: Int? = nil,
        gender: String? = nil,
        reasonForUse: String? = nil,
        photoURL: String? = nil,
        authProvider: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.email = email
        self.displayName = displayName
        self.age = age
        self.gender = gender
        self.reasonForUse = reasonForUse
        self.photoURL = photoURL
        self.authProvider = authProvider
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let email = data["email"] as? String else { return nil }

        self.email = email
        self.displayName = data["displayName"] as? String
        self.age = data["age"] as? Int
        self.gender = data["gender"] as? String
        self.reasonForUse = data["reasonForUse"] as? String
        self.photoURL = data["photoURL"] as? String
        self.authProvider = data["authProvider"] as? String
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    var genderLabel: String? {
        guard let gender,
              let option = GenderOption(rawValue: gender) else { return nil }
        return option.label
    }

    var isComplete: Bool {
        guard let age, (13...120).contains(age),
              let gender, !gender.isEmpty,
              let reasonForUse, !reasonForUse.isEmpty else {
            return false
        }
        return true
    }

    func firestoreData() -> [String: Any] {
        var data: [String: Any] = [
            "email": email,
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: updatedAt),
        ]
        if let displayName, !displayName.isEmpty {
            data["displayName"] = displayName
        }
        if let age {
            data["age"] = age
        }
        if let gender, !gender.isEmpty {
            data["gender"] = gender
        }
        if let reasonForUse, !reasonForUse.isEmpty {
            data["reasonForUse"] = reasonForUse
        }
        if let photoURL, !photoURL.isEmpty {
            data["photoURL"] = photoURL
        }
        if let authProvider, !authProvider.isEmpty {
            data["authProvider"] = authProvider
        }
        return data
    }
}

struct RegistrationProfileInput: Equatable {
    let displayName: String
    let age: Int
    let gender: GenderOption
    let reasonForUse: String
}
