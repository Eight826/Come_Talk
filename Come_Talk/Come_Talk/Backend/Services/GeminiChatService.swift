//
//  GeminiChatService.swift
//  Come_Talk
//
//  Firebase AI Logic 多輪對話服務（Gemini API key 由 Firebase 雲端管理）。
//

import FirebaseAILogic
import Foundation

@MainActor
final class GeminiChatService {
    private let ai: FirebaseAI
    private var model: GenerativeModel
    private var chat: Chat
    private var activeModelName: String
    private var conversationHistory: [ModelContent]
    private var priorSummaryContext: String?
    private var crisisProtocolActive: Bool

    private static let primaryModelName = "gemini-2.5-flash"
    /// 主模型忙碌時的備援（較輕量、配額壓力通常較小）。
    private static let fallbackModelName = "gemini-2.5-flash-lite"
    private static let maxSendAttempts = 2
    private static let retryDelayNanoseconds: UInt64 = 1_500_000_000

    init(existingMessages: [ChatMessage] = [], priorSummaryContext: String? = nil) {
        guard FirebaseBootstrap.isConfigured else {
            fatalError("Firebase must be configured before creating GeminiChatService.")
        }
        ai = FirebaseAI.firebaseAI(backend: .googleAI())
        activeModelName = Self.primaryModelName
        self.priorSummaryContext = priorSummaryContext
        conversationHistory = Self.modelHistory(from: existingMessages)
        crisisProtocolActive = CrisisDetector.indicatesCrisis(in: existingMessages)
        model = Self.makeModel(
            ai: ai,
            modelName: activeModelName,
            priorSummaryContext: priorSummaryContext,
            includeCrisisProtocol: crisisProtocolActive
        )
        chat = Self.makeChat(model: model, history: conversationHistory)
    }

    func send(_ text: String) async throws -> String {
        var lastError: Error?

        for attempt in 0..<Self.maxSendAttempts {
            do {
                return try await performSend(text)
            } catch {
                lastError = error
                let mapped = GeminiChatError.from(error)
                guard mapped == .serviceBusy, attempt < Self.maxSendAttempts - 1 else {
                    throw error
                }

                if activeModelName == Self.primaryModelName {
                    switchToFallbackModelPreservingHistory()
                }

                try await Task.sleep(nanoseconds: Self.retryDelayNanoseconds)
            }
        }

        throw lastError ?? GeminiChatError.unknown
    }

    private func performSend(_ text: String) async throws -> String {
        activateCrisisProtocolIfNeeded(for: text)
        do {
            let response = try await chat.sendMessage(text)
            return try reply(from: response, userText: text)
        } catch let error as GenerateContentError {
            // SDK 在 finish_reason != STOP 時會拋錯；max_tokens 時仍可能有可用的部分回覆。
            if case let .responseStoppedEarly(reason, response) = error,
               reason == .maxTokens,
               let reply = response.text, !reply.isEmpty {
                recordExchangeAfterEarlyStop(userText: text, reply: reply)
                return reply
            }
            throw error
        }
    }

    private func reply(from response: GenerateContentResponse, userText: String) throws -> String {
        guard let reply = response.text, !reply.isEmpty else {
            throw GeminiChatError.emptyResponse
        }
        // sendMessage 成功時 Chat 已寫入 history，此處只同步 service 端的 conversationHistory。
        appendToConversationHistory(userText: userText, reply: reply)
        return reply
    }

    /// sendMessage 因 max_tokens 拋錯時，Chat 不會更新 history，需手動補上。
    private func recordExchangeAfterEarlyStop(userText: String, reply: String) {
        let userContent = ModelContent(role: "user", parts: userText)
        let modelContent = ModelContent(role: "model", parts: reply)
        appendToConversationHistory(userText: userText, reply: reply)
        var history = chat.history
        history.append(userContent)
        history.append(modelContent)
        chat.history = history
    }

    private func appendToConversationHistory(userText: String, reply: String) {
        conversationHistory.append(ModelContent(role: "user", parts: userText))
        conversationHistory.append(ModelContent(role: "model", parts: reply))
    }

    private func switchToFallbackModelPreservingHistory() {
        activeModelName = Self.fallbackModelName
        model = Self.makeModel(
            ai: ai,
            modelName: activeModelName,
            priorSummaryContext: priorSummaryContext,
            includeCrisisProtocol: crisisProtocolActive
        )
        chat = Self.makeChat(model: model, history: conversationHistory)
    }

    private func activateCrisisProtocolIfNeeded(for userText: String) {
        guard !crisisProtocolActive else { return }
        guard CrisisDetector.indicatesCrisis(in: userText) else { return }
        crisisProtocolActive = true
        rebuildChatPreservingHistory()
    }

    private func rebuildChatPreservingHistory() {
        model = Self.makeModel(
            ai: ai,
            modelName: activeModelName,
            priorSummaryContext: priorSummaryContext,
            includeCrisisProtocol: crisisProtocolActive
        )
        chat = Self.makeChat(model: model, history: conversationHistory)
    }

    private static func makeModel(
        ai: FirebaseAI,
        modelName: String,
        priorSummaryContext: String?,
        includeCrisisProtocol: Bool
    ) -> GenerativeModel {
        let instruction = CounselingAIConfig.systemInstruction(
            includeCrisisProtocol: includeCrisisProtocol,
            priorSummaryContext: priorSummaryContext
        )
        return ai.generativeModel(
            modelName: modelName,
            generationConfig: CounselingAIConfig.generationConfig,
            systemInstruction: ModelContent(
                role: "system",
                parts: instruction
            )
        )
    }

    private static func makeChat(model: GenerativeModel, history: [ModelContent]) -> Chat {
        if history.isEmpty {
            model.startChat()
        } else {
            model.startChat(history: history)
        }
    }

    static func userFacingMessage(for error: Error) -> String {
        if let summarizeError = error as? GeminiSummarizeError {
            return summarizeError.errorDescription ?? "統整失敗，請稍後再試。"
        }
        if let geminiError = error as? GeminiChatError {
            return geminiError.errorDescription ?? "助理暫時無法回覆，請稍後再試。"
        }
        return GeminiChatError.from(error).errorDescription
            ?? error.localizedDescription
    }

    func resetSession(priorSummaryContext: String? = nil) {
        self.priorSummaryContext = priorSummaryContext
        activeModelName = Self.primaryModelName
        conversationHistory = []
        crisisProtocolActive = false
        model = Self.makeModel(
            ai: ai,
            modelName: activeModelName,
            priorSummaryContext: priorSummaryContext,
            includeCrisisProtocol: false
        )
        chat = model.startChat()
    }

    private static func modelHistory(from messages: [ChatMessage]) -> [ModelContent] {
        messages.map { message in
            let role = message.sender == .user ? "user" : "model"
            return ModelContent(role: role, parts: message.text)
        }
    }
}

enum GeminiChatError: LocalizedError {
    case emptyResponse
    case serviceBusy
    case networkUnavailable
    case unknown

    var errorDescription: String? {
        switch self {
        case .emptyResponse:
            "助理沒有回傳內容，請再試一次。"
        case .serviceBusy:
            "助理伺服器目前較忙碌，請稍後再試一次。"
        case .networkUnavailable:
            "網路連線不穩，請檢查網路後再試。"
        case .unknown:
            "助理暫時無法回覆，請稍後再試。"
        }
    }

    static func from(_ error: Error) -> GeminiChatError {
        if let contentError = error as? GenerateContentError {
            switch contentError {
            case .responseStoppedEarly(let reason, let response):
                if reason == .maxTokens {
                    return response.text?.isEmpty == false ? .unknown : .emptyResponse
                }
                return .unknown
            case .promptBlocked:
                return .unknown
            case .internalError, .promptImageContentError:
                break
            }
        }

        let combined = [
            error.localizedDescription,
            String(describing: error),
            (error as NSError).userInfo[NSLocalizedDescriptionKey] as? String,
        ]
        .compactMap { $0 }
        .joined(separator: " ")
        .lowercased()

        if combined.contains("high demand")
            || combined.contains("try again later")
            || combined.contains("status\": \"internal\"")
            || combined.contains("status code: 500") {
            return .serviceBusy
        }

        if combined.contains("network")
            || combined.contains("offline")
            || combined.contains("not connected") {
            return .networkUnavailable
        }

        if combined.contains("empty") {
            return .emptyResponse
        }

        return .unknown
    }
}
