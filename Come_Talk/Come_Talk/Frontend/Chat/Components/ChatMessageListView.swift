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
                    Text(dateSectionTitle)
                        .font(.system(size: 11, weight: .medium))
                        .tracking(2)
                        .textCase(.uppercase)
                        .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 32)
                        .padding(.top, 8)

                    ForEach(messages) { message in
                        ChatBubbleView(
                            message: message,
                            userPhotoURL: userPhotoURL,
                            onQuickReply: onQuickReply
                        )
                        .id(message.id)
                        .padding(.bottom, 40)
                    }

                    if showTypingIndicator {
                        ChatTypingIndicatorView()
                            .padding(.bottom, 40)
                    }

                    Color.clear
                        .frame(height: 1)
                        .id("bottom")
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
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
