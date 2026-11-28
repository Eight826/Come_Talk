//
//  IslandStateRepository.swift
//  Come_Talk
//
//  users/{uid}/island/state 讀取與初始化。
//  xp / sessionCount 的累加寫在 ChatHistoryRepository.archiveSummary（batch）與 TaskRepository.claim（transaction）。
//

import FirebaseFirestore
import Foundation

struct IslandStateRepository {
    func fetch(userId: String) async throws -> IslandState? {
        let snapshot = try await FirestorePaths.islandState(userId).getDocument()
        guard snapshot.exists else { return nil }
        return IslandState(document: snapshot)
    }

    /// 舊帳號（只有 chat_history、沒有 island/state）首次載入時建立狀態文件。
    /// xp 依規則「每次最多 +100」，從 min(統整次數 × 50, 100) 起算。
    func bootstrap(userId: String, sessionCount: Int) async throws -> IslandState {
        let state = IslandState(
            xp: min(sessionCount * IslandGrowthProgress.xpPerSession, TaskDefinition.maxRewardXP),
            sessionCount: sessionCount,
            stage: sessionCount >= 1 ? .hatched : .egg,
            mood: .normal,
            updatedAt: nil
        )
        try await FirestorePaths.islandState(userId).setData(state.firestoreData())
        return state
    }
}
