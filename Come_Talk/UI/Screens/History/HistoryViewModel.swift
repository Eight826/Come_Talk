//
//  HistoryViewModel.swift
//  Come_Talk
//

import Foundation

@MainActor
@Observable
final class HistoryViewModel {
    private(set) var sessions: [ChatHistorySession] = []
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    private(set) var hasMore = false
    private(set) var deletingSessionId: String?
    /// nil = 全部；非 nil = 只看該心情（where mood == x，依 savedAt 由新到舊）
    private(set) var moodFilter: MascotMood?
    var errorMessage: String?
    var deleteErrorMessage: String?

    static let pageSize = 20

    private let chatHistoryRepository = ChatHistoryRepository()
    /// Repository 自訂游標（內含 DocumentSnapshot），ViewModel 不需 import Firestore
    private var nextCursor: ChatHistoryCursor?
    /// 切換篩選時丟棄舊請求的結果
    private var requestGeneration = 0

    func loadHistory(userId: String) async {
        guard FirebaseBootstrap.isConfigured else {
            errorMessage = "Firebase 尚未初始化，請重新啟動 App。"
            return
        }

        requestGeneration += 1
        let generation = requestGeneration
        isLoading = true
        errorMessage = nil
        defer { if generation == requestGeneration { isLoading = false } }

        do {
            let page = try await chatHistoryRepository.loadPage(
                userId: userId,
                mood: moodFilter,
                pageSize: Self.pageSize
            )
            guard generation == requestGeneration else { return }
            sessions = page.sessions
            nextCursor = page.nextCursor
            hasMore = page.nextCursor != nil
        } catch {
            guard generation == requestGeneration else { return }
            sessions = []
            nextCursor = nil
            hasMore = false
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    /// 最後一列出現時呼叫：以 start(afterDocument:) 載入下一頁。
    func loadNextPageIfNeeded(userId: String, currentSession: ChatHistorySession) async {
        guard currentSession.id == sessions.last?.id,
              hasMore, !isLoading, !isLoadingMore,
              let cursor = nextCursor else { return }

        let generation = requestGeneration
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let page = try await chatHistoryRepository.loadPage(
                userId: userId,
                mood: moodFilter,
                after: cursor,
                pageSize: Self.pageSize
            )
            guard generation == requestGeneration else { return }
            let existingIds = Set(sessions.map(\.id))
            sessions.append(contentsOf: page.sessions.filter { !existingIds.contains($0.id) })
            nextCursor = page.nextCursor
            hasMore = page.nextCursor != nil
        } catch {
            guard generation == requestGeneration else { return }
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    func setMoodFilter(_ mood: MascotMood?, userId: String) async {
        guard mood != moodFilter else { return }
        moodFilter = mood
        sessions = []
        nextCursor = nil
        hasMore = false
        await loadHistory(userId: userId)
    }

    func deleteSession(userId: String, session: ChatHistorySession) async {
        deletingSessionId = session.id
        deleteErrorMessage = nil
        defer { deletingSessionId = nil }

        do {
            try await chatHistoryRepository.deleteSession(userId: userId, sessionId: session.id)
            sessions.removeAll { $0.id == session.id }
        } catch {
            deleteErrorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    static func formattedSavedAt(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_TW")
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
