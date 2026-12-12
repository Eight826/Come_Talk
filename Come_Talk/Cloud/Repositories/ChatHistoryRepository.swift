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

/// 分頁游標：包住 Firestore 的 DocumentSnapshot，ViewModel 只拿得到不透明型別。
struct ChatHistoryCursor {
    fileprivate let snapshot: DocumentSnapshot
}

struct ChatHistoryPage {
    let sessions: [ChatHistorySession]
    /// nil 表示沒有下一頁
    let nextCursor: ChatHistoryCursor?
}

struct ChatHistoryRepository {
    private var db: Firestore { Firestore.firestore() }
    private let sessionLimit = 50

    private func historyCollection(userId: String) -> CollectionReference {
        FirestorePaths.chatHistory(userId)
    }

    /// 統整完成：以單一 WriteBatch 同時寫入
    /// - users/{uid}/chat_history/{sessionId}
    /// - users/{uid}/mood_logs/{autoId}（source = summary）
    /// - users/{uid}/island/state（xp、sessionCount 以 FieldValue.increment 累加）
    /// 刪除暫存 messages 不在此 batch 內（由呼叫端另行處理）。
    /// - Returns: 新報告的 sessionId
    @discardableResult
    func archiveSummary(
        userId: String,
        summary: String,
        messageCount: Int,
        mood: MascotMood,
        xpGain: Int? = nil,
        savedAt: Date = Date()
    ) async throws -> String {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let xpGain = xpGain ?? IslandGrowthProgress.xpPerSession
        let session = ChatHistorySession(
            savedAt: savedAt,
            summary: summary,
            messageCount: messageCount,
            mood: mood
        )

        let batch = db.batch()
        batch.setData(
            session.firestoreData(),
            forDocument: historyCollection(userId: userId).document(session.id)
        )
        batch.setData(
            MoodLog.firestoreData(mood: mood, source: .summary, sessionId: session.id),
            forDocument: FirestorePaths.moodLogs(userId).document()
        )
        batch.setData(
            [
                "xp": FieldValue.increment(Int64(xpGain)),
                "sessionCount": FieldValue.increment(Int64(1)),
                "stage": IslandStage.hatched.rawValue,
                "mood": mood.schemaKey,
                "updatedAt": FieldValue.serverTimestamp(),
            ],
            forDocument: FirestorePaths.islandState(userId),
            merge: true
        )
        try await batch.commit()
        UsageStatsRepository().record(.summaries, mood: mood)
        return session.id
    }

    /// 游標分頁：每頁 `pageSize` 筆，依 savedAt 由新到舊；`mood` 非 nil 時只列該心情
    /// （where mood == x + orderBy savedAt desc，需複合索引 mood ASC / savedAt DESC）。
    func loadPage(
        userId: String,
        mood: MascotMood? = nil,
        after cursor: ChatHistoryCursor? = nil,
        pageSize: Int = 20
    ) async throws -> ChatHistoryPage {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        var query: Query = historyCollection(userId: userId)
        if let mood {
            query = query.whereField("mood", isEqualTo: mood.schemaKey)
        }
        query = query.order(by: "savedAt", descending: true).limit(to: pageSize)
        if let cursor {
            query = query.start(afterDocument: cursor.snapshot)
        }

        let snapshot = try await query.getDocuments()
        let sessions = snapshot.documents.compactMap { ChatHistorySession(document: $0) }
        let nextCursor = snapshot.documents.count == pageSize
            ? snapshot.documents.last.map(ChatHistoryCursor.init(snapshot:))
            : nil
        return ChatHistoryPage(sessions: sessions, nextCursor: nextCursor)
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

    /// 統整次數：伺服器端 count 聚合查詢，不下載文件、沒有 50 筆上限。
    func historyCount(userId: String) async throws -> Int {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let snapshot = try await historyCollection(userId: userId)
            .count
            .getAggregation(source: .server)
        return snapshot.count.intValue
    }

    /// 舊寫法：下載最多 `sessionLimit` 份文件再數（超過 50 次會卡住）。
    /// 保留作為與 `historyCount` 的效能對比用，正式流程請勿使用。
    func historyCountLegacy(userId: String) async throws -> Int {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let sessions = try await loadSessions(userId: userId)
        return sessions.count
    }

    /// 只讀取 `since` 之後的報告（依 savedAt 由新到舊），供連續天數等近期統計使用。
    func loadSessions(userId: String, since: Date) async throws -> [ChatHistorySession] {
        guard FirebaseBootstrap.isConfigured else {
            throw ChatHistoryRepositoryError.notConfigured
        }

        let snapshot = try await historyCollection(userId: userId)
            .whereField("savedAt", isGreaterThanOrEqualTo: Timestamp(date: since))
            .order(by: "savedAt", descending: true)
            .getDocuments()

        return snapshot.documents.compactMap { ChatHistorySession(document: $0) }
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
