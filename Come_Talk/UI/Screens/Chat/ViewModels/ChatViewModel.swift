//
//  ChatViewModel.swift
//  Come_Talk
//
//  聊天狀態與 Gemini 送訊流程。
//

import FirebaseAuth
import FirebaseFirestore
import Foundation

struct ChatSummaryPresentation: Identifiable, Equatable {
    let id = UUID()
    let summary: String
    let savedAt: Date
}

@MainActor
@Observable
final class ChatViewModel {
    private static let chatSessionActiveKey = "chatSessionWasActive"
    /// 暫時不把 Firestore 對話與過往統整送進 Gemini，降低 context 用量。
    private static let sendRemoteHistoryToGemini = false

    private(set) var messages: [ChatMessage] = []
    private(set) var isLoading = false
    private(set) var isLoadingHistory = false
    private(set) var isSummarizing = false
    private(set) var userPhotoURL: String?
    var errorMessage: String?
    var summaryPresentation: ChatSummaryPresentation?
    /// 統整寫入成功後回傳最新 island/state（含偵測心情）
    var onSummarySaved: ((IslandState) -> Void)?

    /// 與頂部標題風格一致的中文區塊標題（每次進入聊天隨機其一）
    let dateSectionTitle: String = [
        "今天想說的話",
        "今日回顧",
        "今天聊了什麼",
    ].randomElement()!

    private let userId: String
    private var chatService: GeminiChatService?
    private var priorSummaryContext: String?
    private var sendTask: Task<Void, Never>?
    private var summarizeTask: Task<Void, Never>?
    private let messageRepository = ChatMessageRepository()
    private let chatHistoryRepository = ChatHistoryRepository()
    private let summarizeService = GeminiSummarizeService()
    private let userRepository = UserRepository()
    private let islandStateRepository = IslandStateRepository()
    private let taskRepository = TaskRepository()
    private let helpResourceRepository = HelpResourceRepository()
    private var messageListener: ListenerRegistration?
    private var didInitializeChatService = false
    private var sessionStartedAt = Date()

    init(userId: String, chatService: GeminiChatService? = nil) {
        self.userId = userId
        self.chatService = chatService
    }

    var canSummarize: Bool {
        !messages.isEmpty && !isLoading && !isLoadingHistory && !isSummarizing
    }

    func startObserving() {
        guard messageListener == nil else { return }
        guard FirebaseBootstrap.isConfigured else {
            errorMessage = "Firebase 尚未初始化，請重新啟動 App。"
            return
        }

        UserDefaults.standard.set(true, forKey: Self.chatSessionActiveKey)
        isLoadingHistory = true

        Task {
            await recoverOrphanedMessagesIfNeeded()
            if Self.sendRemoteHistoryToGemini {
                priorSummaryContext = await loadPriorSummaryContext()
                // 由第一次 snapshot 帶著歷史初始化 Gemini（見 handleMessagesUpdate）
            } else {
                priorSummaryContext = nil
                // 先以空歷史初始化 Gemini，之後 snapshot 只負責同步畫面
                initializeChatServiceIfNeeded()
            }
            // 即時同步不受「是否送歷史給 Gemini」開關影響，一律開啟監聽
            attachMessageListener()
            // 預載求助資源，危機協議 prompt 會使用最新清單（失敗則用寫死內容）
            _ = await helpResourceRepository.fetchActiveOrFallback()
            await loadUserPhotoURL()
        }
    }

    private func attachMessageListener() {
        guard messageListener == nil else { return }
        messageListener = messageRepository.observeMessages(userId: userId) { [weak self] loaded in
            Task { @MainActor in
                self?.handleMessagesUpdate(loaded)
            }
        }
    }

    func stopObserving() {
        messageListener?.remove()
        messageListener = nil
        sendTask?.cancel()
        summarizeTask?.cancel()
    }

    func sendMessage(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isLoading, !isLoadingHistory, !isSummarizing else { return }

        if chatService == nil {
            errorMessage = "聊天服務尚未就緒，請稍後再試。"
            return
        }

        errorMessage = nil
        let userMessage = ChatMessage(text: trimmed, sender: .user, timestamp: Date())
        appendMessageIfNeeded(userMessage)
        persistMessage(userMessage)

        sendTask?.cancel()
        sendTask = Task {
            await performSend(trimmed)
        }
    }

    func sendQuickReply(_ text: String) {
        sendMessage(text)
    }

    func dismissError() {
        errorMessage = nil
    }

    func clearSummaryPresentation() {
        summaryPresentation = nil
    }

    func summarizeAndFinish() {
        guard canSummarize else { return }

        let sessionMessages = sessionMessagesForCurrentChat()
        guard sessionMessages.count >= 2 else {
            errorMessage = GeminiSummarizeError.insufficientContent.errorDescription
            return
        }

        summarizeTask?.cancel()
        summarizeTask = Task {
            await performSummarize(sessionMessages: sessionMessages)
        }
    }

    func dismissWithoutSummary() async {
        await clearVolatileSession()
        UserDefaults.standard.set(false, forKey: Self.chatSessionActiveKey)
    }

    private func performSummarize(sessionMessages: [ChatMessage]) async {
        isSummarizing = true
        errorMessage = nil
        defer { isSummarizing = false }

        do {
            let result = try await summarizeService.summarize(messages: sessionMessages)
            guard !Task.isCancelled else { return }

            // 單一 WriteBatch：chat_history + mood_logs + island/state（increment）
            try await chatHistoryRepository.archiveSummary(
                userId: userId,
                summary: result.summary,
                messageCount: sessionMessages.count,
                mood: result.detectedMood
            )
            guard !Task.isCancelled else { return }

            let newState = await loadIslandStateAfterArchive(mood: result.detectedMood)
            guard !Task.isCancelled else { return }
            onSummarySaved?(newState)

            // 任務進度（「今天完成一次統整」、累積統整里程碑）；失敗不影響統整結果
            let sessionCount = newState.sessionCount
            Task { [taskRepository, userId] in
                await taskRepository.recordSummaryCompleted(userId: userId, sessionCount: sessionCount)
            }

            await clearVolatileSession()
            UserDefaults.standard.set(false, forKey: Self.chatSessionActiveKey)

            summaryPresentation = ChatSummaryPresentation(
                summary: result.summary,
                savedAt: Date()
            )
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = GeminiChatService.userFacingMessage(for: error)
        }
    }

    private func clearVolatileSession() async {
        sendTask?.cancel()
        do {
            try await messageRepository.deleteAllMessages(userId: userId)
        } catch {
            errorMessage = "清除對話失敗：\((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)"
        }

        messages = []
        let summaryContext = Self.sendRemoteHistoryToGemini ? priorSummaryContext : nil
        chatService?.resetSession(priorSummaryContext: summaryContext)
        didInitializeChatService = false
        sessionStartedAt = Date()
        if !Self.sendRemoteHistoryToGemini {
            initializeChatServiceIfNeeded()
        }
    }

    /// batch 後讀回 island/state；讀不到時退回 count 聚合推算。
    private func loadIslandStateAfterArchive(mood: MascotMood) async -> IslandState {
        if let state = try? await islandStateRepository.fetch(userId: userId) {
            return state
        }
        let count = (try? await chatHistoryRepository.historyCount(userId: userId)) ?? 1
        return IslandState(
            xp: count * IslandGrowthProgress.xpPerSession,
            sessionCount: count,
            stage: .hatched,
            mood: mood,
            updatedAt: nil
        )
    }

    private func recoverOrphanedMessagesIfNeeded() async {
        let wasActive = UserDefaults.standard.bool(forKey: Self.chatSessionActiveKey)
        guard wasActive else { return }

        do {
            let existing = try await messageRepository.loadMessages(userId: userId)
            guard !existing.isEmpty else { return }
            try await messageRepository.deleteAllMessages(userId: userId)
            messages = []
        } catch {
            // 孤兒清除失敗不阻擋進入聊天
        }
    }

    private func loadPriorSummaryContext() async -> String? {
        do {
            let sessions = try await chatHistoryRepository.loadRecentSummaries(userId: userId, limit: 2)
            return GeminiSummarizeService.contextBlock(from: sessions)
        } catch {
            return nil
        }
    }

    private func initializeChatServiceIfNeeded() {
        guard !didInitializeChatService else { return }
        didInitializeChatService = true
        sessionStartedAt = Date()
        isLoadingHistory = false
        chatService = GeminiChatService(
            existingMessages: [],
            priorSummaryContext: Self.sendRemoteHistoryToGemini ? priorSummaryContext : nil
        )
    }

    private func handleMessagesUpdate(_ loaded: [ChatMessage]) {
        let loadedIDs = Set(loaded.map(\.id))
        var merged = loaded

        for localMessage in messages where !loadedIDs.contains(localMessage.id) {
            merged.append(localMessage)
        }

        merged.sort { $0.timestamp < $1.timestamp }
        messages = merged
        isLoadingHistory = false

        if !didInitializeChatService {
            let historyForGemini = Self.sendRemoteHistoryToGemini ? merged : []
            didInitializeChatService = true
            sessionStartedAt = Date()
            chatService = GeminiChatService(
                existingMessages: historyForGemini,
                priorSummaryContext: Self.sendRemoteHistoryToGemini ? priorSummaryContext : nil
            )
        }
    }

    private func sessionMessagesForCurrentChat() -> [ChatMessage] {
        messages.filter { $0.timestamp >= sessionStartedAt }
    }

    private func appendMessageIfNeeded(_ message: ChatMessage) {
        guard !messages.contains(where: { $0.id == message.id }) else { return }
        messages.append(message)
    }

    private func performSend(_ text: String) async {
        guard let chatService else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let reply = try await chatService.send(text)
            guard !Task.isCancelled else { return }
            let assistantMessage = ChatMessage(
                text: reply,
                sender: .assistant,
                timestamp: Date(),
                animateAsNew: true
            )
            appendMessageIfNeeded(assistantMessage)
            persistMessage(assistantMessage)
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = GeminiChatService.userFacingMessage(for: error)
        }
    }

    private func persistMessage(_ message: ChatMessage) {
        Task {
            do {
                try await messageRepository.saveMessage(userId: userId, message: message)
            } catch {
                errorMessage = "訊息儲存失敗：\((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)"
            }
        }
    }

    private func loadUserPhotoURL() async {
        if let authPhotoURL = Auth.auth().currentUser?.photoURL?.absoluteString {
            userPhotoURL = authPhotoURL
            return
        }

        do {
            let profile = try await userRepository.fetchProfile(userId: userId)
            userPhotoURL = profile?.photoURL
        } catch {
            userPhotoURL = nil
        }
    }
}
