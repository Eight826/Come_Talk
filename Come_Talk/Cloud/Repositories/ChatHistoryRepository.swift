//
//  ChatHistoryRepository.swift
//  Come_Talk
//

import FirebaseFirestore
import Foundation

enum ChatHistoryRepositoryError: LocalizedError {
    case notConfigured

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            "Firebase 尚未初始化，請重新啟動 App。"
        }
    }
}

struct ChatHistoryRepository {
    private var db: Firestore { Firestore.firestore() }
    private let sessionLimit = 50

    private func historyCollection(userId: String) -> CollectionReference {
        db.collection("users").document(userId).collection("chat_history")
    }

    func saveSummaryReport(
        userId: String,
        summary: String,
        messageCount: Int,
        savedAt: Date = Date()
    ) async throws {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let session = ChatHistorySession(
            savedAt: savedAt,
            summary: summary,
            messageCount: messageCount
        )
        let ref = historyCollection(userId: userId).document(session.id)
        try await ref.setData(session.firestoreData())
    }

    func loadRecentSummaries(userId: String, limit: Int = 2) async throws -> [ChatHistorySession] {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let snapshot = try await historyCollection(userId: userId)
            .order(by: "savedAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { ChatHistorySession(document: $0) }
            .filter { !$0.displaySummary.isEmpty }
    }

    func historyCount(userId: String) async throws -> Int {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let sessions = try await loadSessions(userId: userId)
        return sessions.count
    }

    func hasAnyHistory(userId: String) async throws -> Bool {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let snapshot = try await historyCollection(userId: userId)
            .order(by: "savedAt", descending: true)
            .limit(to: 1)
            .getDocuments()

        return !snapshot.documents.isEmpty
    }

    func loadSessions(userId: String) async throws -> [ChatHistorySession] {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let snapshot = try await historyCollection(userId: userId)
            .order(by: "savedAt", descending: true)
            .limit(to: sessionLimit)
            .getDocuments()

        return snapshot.documents.compactMap { ChatHistorySession(document: $0) }
    }

    func deleteSession(userId: String, sessionId: String) async throws {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        try await historyCollection(userId: userId).document(sessionId).delete()
    }
}
