//
//  MoodLog.swift
//  Come_Talk
//
//  心情紀錄（users/{uid}/mood_logs/{id}）。
//

import FirebaseFirestore
import Foundation

enum MoodLogSource: String {
    /// 統整報告偵測的心情
    case summary
    /// 使用者手動打卡
    case checkin
}

struct MoodLog: Identifiable, Equatable {
    let id: String
    let mood: MascotMood
    let source: MoodLogSource
    let sessionId: String?
    let createdAt: Date?

    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let mood = MascotMood(schemaKey: data["mood"] as? String ?? ""),
              let source = MoodLogSource(rawValue: data["source"] as? String ?? "") else {
            return nil
        }
        id = document.documentID
        self.mood = mood
        self.source = source
        sessionId = data["sessionId"] as? String
        createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
    }

    static func firestoreData(mood: MascotMood, source: MoodLogSource, sessionId: String?) -> [String: Any] {
        var data: [String: Any] = [
            "mood": mood.schemaKey,
            "source": source.rawValue,
            "createdAt": FieldValue.serverTimestamp(),
        ]
        if let sessionId {
            data["sessionId"] = sessionId
        }
        return data
    }
}
