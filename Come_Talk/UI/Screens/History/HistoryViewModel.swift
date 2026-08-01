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
    private(set) var deletingSessionId: String?
    var errorMessage: String?
    var deleteErrorMessage: String?

    private let chatHistoryRepository = ChatHistoryRepository()

    func loadHistory(userId: String) async {
        guard FirebaseBootstrap.isConfigured else {
            errorMessage = "Firebase 尚未初始化，請重新啟動 App。"
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            sessions = try await chatHistoryRepository.loadSessions(userId: userId)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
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
