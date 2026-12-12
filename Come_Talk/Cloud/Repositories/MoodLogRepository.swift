//
//  MoodLogRepository.swift
//  Come_Talk
//
//  users/{uid}/mood_logs：心情打卡寫入。統整時的心情紀錄由 ChatHistoryRepository.archiveSummary 一併寫入。
//

import FirebaseFirestore
import Foundation

struct MoodLogRepository {
    func addCheckin(userId: String, mood: MascotMood) async throws {
        try await FirestorePaths.moodLogs(userId)
            .addDocument(data: MoodLog.firestoreData(mood: mood, source: .checkin, sessionId: nil))
        UsageStatsRepository().record(.checkins, mood: mood)
    }
}
