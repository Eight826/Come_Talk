//
//  ChatMessageListView.swift
//  Come_Talk
//
//  聊天訊息列表 — ScrollView 與日期標題。
//

import SwiftUI

struct ChatMessageListView: View {
    let messages: [ChatMessage]
    let dateSectionTitle: String
    let showTypingIndicator: Bool
    var userPhotoURL: String?
    var onQuickReply: ((String) -> Void)?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    sectionHeader
                        .padding(.bottom, AppSpacing.xl)
                        .padding(.top, AppSpacing.l)

                    ForEach(messages) { message in
                        ChatBubbleView(
                            message: message,
                            userPhotoURL: userPhotoURL,
                            onQuickReply: onQuickReply
                        )
                        .id(message.id)
                        .padding(.bottom, AppSpacing.l)
                    }

                    if showTypingIndicator {
                        ChatTypingIndicatorView()
                            .padding(.bottom, AppSpacing.l)
                            .transition(.opacity)
                    }

                    Color.clear
                        .frame(height: 1)
                        .id("bottom")
                }
                .padding(.horizontal, AppSpacing.l)
                .padding(.bottom, AppSpacing.s)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: showTypingIndicator) { _, isShowing in
                if isShowing {
                    scrollToBottom(proxy: proxy)
                }
            }
            .onAppear {
                scrollToBottom(proxy: proxy, animated: false)
            }
        }
    }

    private var sectionHeader: some View {
        Text(dateSectionTitle)
            .font(AppFont.footnote.weight(.semibold))
            .foregroundStyle(AppTheme.secondaryLabel)
            .padding(.horizontal, AppSpacing.m)
            .frame(minHeight: 28)
            .glassSurface(cornerRadius: 14, shadow: false)
            .frame(maxWidth: .infinity)
            .accessibilityAddTraits(.isHeader)
    }

    private func scrollToBottom(proxy: ScrollViewProxy, animated: Bool = true) {
        if animated {
            withAnimation(.easeOut(duration: 0.25)) {
                proxy.scrollTo("bottom", anchor: .bottom)
            }
        } else {
            proxy.scrollTo("bottom", anchor: .bottom)
        }
    }
}

#Preview {
    ChatMessageListView(
        messages: ChatPreviewData.messages,
        dateSectionTitle: ChatPreviewData.dateSectionTitle,
        showTypingIndicator: ChatPreviewData.showTypingIndicator
    )
}
