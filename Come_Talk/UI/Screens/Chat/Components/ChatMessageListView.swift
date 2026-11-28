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

    private var sectionHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(hex: 0x6B9E5E).opacity(0.85))

            Text(dateSectionTitle)
                .font(.title3.weight(.bold))
                .foregroundStyle(Color(hex: 0x701A75).opacity(0.85))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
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
