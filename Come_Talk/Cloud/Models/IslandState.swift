//
//  IslandState.swift
//  Come_Talk
//
//  島嶼成長狀態（users/{uid}/island/state）。
//  等級 = xp / 100 + 1，與 IslandGrowthProgress 一致。
//

import FirebaseFirestore
import Foundation

enum IslandStage: String {
    case egg
    case hatched
}

struct IslandState: Equatable {
    var xp: Int
    var sessionCount: Int
    var stage: IslandStage
    var mood: MascotMood
    var updatedAt: Date?

    var level: Int { IslandGrowthProgress.from(xp: xp).level }

    static let initial = IslandState(xp: 0, sessionCount: 0, stage: .egg, mood: .normal, updatedAt: nil)

    init(xp: Int, sessionCount: Int, stage: IslandStage, mood: MascotMood, updatedAt: Date?) {
        self.xp = xp
        self.sessionCount = sessionCount
        self.stage = stage
        self.mood = mood
        self.updatedAt = updatedAt
    }

    init?(document: DocumentSnapshot) {
        guard let data = document.data() else { return nil }
        xp = max(firestoreInt(data["xp"]) ?? 0, 0)
        sessionCount = max(firestoreInt(data["sessionCount"]) ?? 0, 0)
        stage = IslandStage(rawValue: data["stage"] as? String ?? "") ?? (sessionCount >= 1 ? .hatched : .egg)
        mood = MascotMood(schemaKey: data["mood"] as? String ?? "") ?? .normal
        updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
    }

    func firestoreData() -> [String: Any] {
        [
            "xp": xp,
            "sessionCount": sessionCount,
            "stage": stage.rawValue,
            "mood": mood.schemaKey,
            "updatedAt": FieldValue.serverTimestamp(),
        ]
    }
}
