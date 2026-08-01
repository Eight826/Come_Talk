//
//  GeminiSummarizeService.swift
//  Come_Talk
//
//  一次性對話統整（generateContent，非多輪 Chat）。
//

import FirebaseAILogic
import Foundation

@MainActor
struct GeminiSummarizeService {
    private static let modelName = "gemini-2.5-flash"
    private static let summaryCharacterCapPerEntry = 500

    private struct StructuredSummarizePayload: Decodable {
        let summary: String
        let mood: String
    }

    func summarize(messages: [ChatMessage]) async throws -> ConversationSummarizeResult {
        guard FirebaseBootstrap.isConfigured else {
            throw GeminiChatError.unknown
        }

        let transcript = Self.transcript(from: messages)
        guard !transcript.isEmpty else {
            throw GeminiSummarizeError.insufficientContent
        }

        let ai = GeminiModelFactory.firebaseAI()
        let model = GeminiModelFactory.summarizeModel(ai: ai, modelName: Self.modelName)

        let prompt = """
        請統整以下對話紀錄，產出列點式重點報告，並判斷使用者的主要情緒：

        \(transcript)
        """

        let response = try await model.generateContent(prompt)
        guard let rawText = response.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawText.isEmpty else {
            throw GeminiChatError.emptyResponse
        }

        return Self.parseStructuredResponse(rawText)
    }

    static func contextBlock(from sessions: [ChatHistorySession]) -> String? {
        let blocks = sessions.compactMap { session -> String? in
            let text = session.displaySummary.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return nil }
            let capped = String(text.prefix(summaryCharacterCapPerEntry))
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_TW")
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            let dateLabel = formatter.string(from: session.savedAt)
            return "（\(dateLabel)）\n\(capped)"
        }

        guard !blocks.isEmpty else { return nil }

        return """
        【過往統整摘要（僅供參考，勿重複詢問已談內容）】
        \(blocks.enumerated().map { index, block in
            "--- 第 \(index + 1) 份 ---\n\(block)"
        }.joined(separator: "\n\n"))
        """
    }

    private static func parseStructuredResponse(_ rawText: String) -> ConversationSummarizeResult {
        guard let data = rawText.data(using: .utf8),
              let payload = try? JSONDecoder().decode(StructuredSummarizePayload.self, from: data) else {
            return ConversationSummarizeResult(summary: rawText, detectedMood: .normal)
        }

        let summary = payload.summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !summary.isEmpty else {
            return ConversationSummarizeResult(summary: rawText, detectedMood: .normal)
        }

        let mood = MascotMood(schemaKey: payload.mood) ?? .normal
        return ConversationSummarizeResult(summary: summary, detectedMood: mood)
    }

    private static func transcript(from messages: [ChatMessage]) -> String {
        messages
            .sorted { $0.timestamp < $1.timestamp }
            .map { message in
                let role = message.sender == .user ? "使用者" : AppTheme.assistantName
                return "\(role)：\(message.text)"
            }
            .joined(separator: "\n")
    }
}

enum GeminiSummarizeError: LocalizedError {
    case insufficientContent

    var errorDescription: String? {
        switch self {
        case .insufficientContent:
            "對話內容不足，請再多聊幾句後再統整。"
        }
    }
}
