//
//  ChatHistorySession.swift
//  Come_Talk
//
//  統整報告歸檔（users/{uid}/chat_history）。
//

import FirebaseFirestore
import Foundation

struct ChatHistorySession: Identifiable, Equatable {
    let id: String
    let savedAt: Date
    let summary: String?
    let messageCount: Int?
    /// 統整偵測心情（normal/happy/sad/angry）；舊報告可能沒有
    let mood: MascotMood?
    let messages: [ChatMessage]

    var displaySummary: String {
        if let summary, !summary.isEmpty {
            return summary
        }
        return legacyMessagesPreview
    }

    var isLegacyFormat: Bool {
        (summary == nil || summary?.isEmpty == true) && !messages.isEmpty
    }

    init(
        id: String = UUID().uuidString,
        savedAt: Date,
        summary: String? = nil,
        messageCount: Int? = nil,
        mood: MascotMood? = nil,
        messages: [ChatMessage] = []
    ) {
        self.id = id
        self.savedAt = savedAt
        self.summary = summary
        self.messageCount = messageCount
        self.mood = mood
        self.messages = messages
    }

    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let savedTimestamp = data["savedAt"] as? Timestamp else {
            return nil
        }

        self.id = document.documentID
        self.savedAt = savedTimestamp.dateValue()
        self.summary = data["summary"] as? String
        self.messageCount = data["messageCount"] as? Int
        self.mood = (data["mood"] as? String).flatMap { MascotMood(schemaKey: $0) }

        if let rawMessages = data["messages"] as? [[String: Any]] {
            self.messages = rawMessages.compactMap { ChatHistorySession.message(from: $0) }
        } else {
            self.messages = []
        }
    }

    func firestoreData() -> [String: Any] {
        var data: [String: Any] = [
            "savedAt": Timestamp(date: savedAt),
        ]
        if let summary, !summary.isEmpty {
            data["summary"] = summary
        }
        if let messageCount {
            data["messageCount"] = messageCount
        }
        if let mood {
            data["mood"] = mood.schemaKey
        }
        return data
    }

    var summaryPreview: String {
        let text = displaySummary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "尚無摘要" }
        let firstLine = text.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
            .first
            .map(String.init) ?? text
        if firstLine.count <= 40 {
            return firstLine
        }
        return String(firstLine.prefix(40)) + "…"
    }

    private var legacyMessagesPreview: String {
        guard !messages.isEmpty else { return "" }
        let lines = messages.prefix(5).map { message in
            let role = message.sender == .user ? "使用者" : AppTheme.assistantName
            return "• \(role)：\(message.text)"
        }
        return "【舊版對話紀錄】\n" + lines.joined(separator: "\n")
    }

    private static func message(from data: [String: Any]) -> ChatMessage? {
        guard let idString = data["id"] as? String,
              let uuid = UUID(uuidString: idString),
              let text = data["text"] as? String,
              let senderRaw = data["sender"] as? String,
              let sender = ChatSender(rawValue: senderRaw) else {
            return nil
        }

        let timestamp = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        let quickReplies = data["quickReplies"] as? [String] ?? []
        return ChatMessage(
            id: uuid,
            text: text,
            sender: sender,
            timestamp: timestamp,
            quickReplies: quickReplies
        )
    }
}
