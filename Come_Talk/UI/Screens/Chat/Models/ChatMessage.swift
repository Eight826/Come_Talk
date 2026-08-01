//
//  ChatMessage.swift
//  Come_Talk
//
//  聊天訊息模型（本階段使用假資料）。
//

import Foundation

struct ChatMessage: Identifiable, Equatable {
    let id: UUID
    let text: String
    let sender: ChatSender
    let timestamp: Date
    var quickReplies: [String]
    var animateAsNew: Bool

    init(
        id: UUID = UUID(),
        text: String,
        sender: ChatSender,
        timestamp: Date,
        quickReplies: [String] = [],
        animateAsNew: Bool = false
    ) {
        self.id = id
        self.text = text
        self.sender = sender
        self.timestamp = timestamp
        self.quickReplies = quickReplies
        self.animateAsNew = animateAsNew
    }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "hh:mm a"
        return formatter.string(from: timestamp)
    }

    var relativeTimeLabel: String {
        let interval = Date().timeIntervalSince(timestamp)
        if interval < 60 {
            return "Just now"
        }
        return formattedTime
    }
}

// MARK: - 預覽假資料

enum ChatPreviewData {
    private static var calendar: Calendar { Calendar.current }

    private static func today(hour: Int, minute: Int) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        return calendar.date(from: components) ?? Date()
    }

    static let messages: [ChatMessage] = [
        ChatMessage(
            text: "The quiet of the morning feels different today. Like a canvas waiting for a whisper. What colors are your thoughts painting right now?",
            sender: .assistant,
            timestamp: today(hour: 9, minute: 12)
        ),
        ChatMessage(
            text: "I'm feeling a sense of quiet anticipation. Like something beautiful is about to begin, but I can't quite see it yet. Just weightless.",
            sender: .user,
            timestamp: today(hour: 9, minute: 14)
        ),
        ChatMessage(
            text: "Anticipation is the heartbeat of the soul. It's the light that arrives before the sun. Hold onto that weightlessness; it's where your truest self resides.",
            sender: .assistant,
            timestamp: Date(),
            quickReplies: ["Tell me more", "How do I hold it?"],
            animateAsNew: true
        )
    ]

    static let showTypingIndicator = true
    static let dateSectionTitle = "Echoes of Today"
}
