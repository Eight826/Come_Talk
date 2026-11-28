//
//  ChatView.swift
//  Come_Talk
//
//  聊天視窗主容器 — 全螢幕對話介面框架。
//

import SwiftUI

struct ChatView: View {
    let userId: String
    var onDismiss: (_ didCompleteSummary: Bool) -> Void

    @Environment(IslandGrowthCoordinator.self) private var islandGrowth
    @State private var viewModel: ChatViewModel
    @State private var inputText = ""
    @State private var showRecording = false
    @State private var showHelpResources = false

    init(userId: String, onDismiss: @escaping (_ didCompleteSummary: Bool) -> Void) {
        self.userId = userId
        self.onDismiss = onDismiss
        _viewModel = State(initialValue: ChatViewModel(userId: userId))
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        ZStack {
            ChatBackgroundView()

            VStack(spacing: 0) {
                ChatTopBarView(
                    isSummarizing: viewModel.isSummarizing,
                    canSummarize: viewModel.canSummarize,
                    onSummarize: { viewModel.summarizeAndFinish() },
                    onShowHelpResources: { showHelpResources = true },
                    onDismiss: dismissChat
                )

                ChatMessageListView(
                    messages: viewModel.messages,
                    dateSectionTitle: viewModel.dateSectionTitle,
                    showTypingIndicator: viewModel.isLoading || viewModel.isLoadingHistory,
                    userPhotoURL: viewModel.userPhotoURL,
                    onQuickReply: { viewModel.sendQuickReply($0) }
                )
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    if let errorMessage = viewModel.errorMessage {
                        chatErrorBanner(message: errorMessage)
                    }

                    ChatInputBarView(
                        text: $inputText,
                        onVoiceTapped: { showRecording = true },
                        onSendTapped: sendMessage
                    )
                    .disabled(viewModel.isLoadingHistory || viewModel.isSummarizing)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .padding(.top, 8)
            }

            if showRecording {
                ChatRecordingOverlayView(onStopRecording: { showRecording = false })
                    .transition(.opacity)
            }
        }
        .background(Color(hex: 0xE8DCF8).opacity(0.35))
        .animation(.easeInOut(duration: 0.3), value: showRecording)
        .onAppear {
            viewModel.onSummarySaved = { newState in
                islandGrowth.applySummaryResult(newState)
            }
            viewModel.startObserving()
        }
        .onDisappear {
            viewModel.stopObserving()
            Task {
                if viewModel.summaryPresentation == nil {
                    await viewModel.dismissWithoutSummary()
                }
            }
        }
        .sheet(isPresented: $showHelpResources) {
            ChatHelpResourcesSheet(onClose: { showHelpResources = false })
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $viewModel.summaryPresentation) { presentation in
            ChatSummaryReportSheet(
                summary: presentation.summary,
                savedAt: presentation.savedAt,
                onComplete: completeSummaryAndDismiss
            )
        }
    }

    private func dismissChat() {
        onDismiss(false)
    }

    private func completeSummaryAndDismiss() {
        viewModel.clearSummaryPresentation()
        onDismiss(true)
    }

    private func sendMessage() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        viewModel.sendMessage(trimmed)
        inputText = ""
    }

    private func chatErrorBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(AppTheme.primary)
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.onSurfaceVariant)
                .lineLimit(2)
            Spacer(minLength: 0)
            Button("關閉") {
                viewModel.dismissError()
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(AppTheme.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AppTheme.surfaceContainerLowest.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    ChatView(userId: "preview-user", onDismiss: { _ in })
        .environment(IslandGrowthCoordinator())
}
