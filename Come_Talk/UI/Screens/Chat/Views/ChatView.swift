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
            AmbientOrbBackground(palette: .automatic)

            VStack(spacing: 0) {
                ChatTopBarView(
                    isSummarizing: viewModel.isSummarizing,
                    canSummarize: viewModel.canSummarize,
                    onSummarize: { viewModel.summarizeAndFinish() },
                    onShowHelpResources: { showHelpResources = true },
                    onDismiss: dismissChat
                )

                if viewModel.messages.isEmpty && !viewModel.isLoadingHistory && !viewModel.isLoading {
                    ChatWelcomeView(onPickStarter: { viewModel.sendMessage($0) })
                        .transition(.opacity)
                } else {
                    ChatMessageListView(
                        messages: viewModel.messages,
                        dateSectionTitle: viewModel.dateSectionTitle,
                        showTypingIndicator: viewModel.isLoading || viewModel.isLoadingHistory,
                        userPhotoURL: viewModel.userPhotoURL,
                        onQuickReply: { viewModel.sendQuickReply($0) }
                    )
                    .transition(.opacity)
                }
            }
            .animation(AppMotion.standard, value: viewModel.messages.isEmpty)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: AppSpacing.s) {
                    if let errorMessage = viewModel.errorMessage {
                        chatErrorBanner(message: errorMessage)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    ChatInputBarView(
                        text: $inputText,
                        onVoiceTapped: { showRecording = true },
                        onSendTapped: sendMessage
                    )
                    .disabled(viewModel.isLoadingHistory || viewModel.isSummarizing)
                    .tutorialTarget(.chatInput)
                }
                .padding(.horizontal, AppSpacing.l)
                .padding(.bottom, AppSpacing.s)
                .padding(.top, AppSpacing.xs)
                .animation(AppMotion.standard, value: viewModel.errorMessage)
            }

            if showRecording {
                ChatRecordingOverlayView(onStopRecording: { showRecording = false })
                    .transition(.opacity)
            }
        }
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
        HStack(spacing: AppSpacing.s) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(AppTheme.destructive)
            Text(message)
                .font(AppFont.footnote)
                .foregroundStyle(AppTheme.label)
                .lineLimit(2)
            Spacer(minLength: 0)
            Button("關閉") {
                viewModel.dismissError()
            }
            .font(AppFont.footnote.weight(.semibold))
            .foregroundStyle(AppTheme.accent)
            .frame(minHeight: AppSpacing.minTouch)
        }
        .padding(.horizontal, AppSpacing.m)
        .glassSurface(cornerRadius: AppRadius.small, shadow: false)
    }
}

#Preview {
    ChatView(userId: "preview-user", onDismiss: { _ in })
        .environment(IslandGrowthCoordinator())
}
