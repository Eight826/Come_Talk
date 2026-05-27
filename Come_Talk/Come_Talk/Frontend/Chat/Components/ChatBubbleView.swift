//
//  ChatBubbleView.swift
//  Come_Talk
//
//  單則聊天氣泡 — 使用者與 AI 兩種玻璃質感樣式。
//

import SwiftUI

struct ChatBubbleView: View {
    let message: ChatMessage
    var userPhotoURL: String?
    var onQuickReply: ((String) -> Void)?

    @State private var appeared = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            if message.sender == .user {
                Spacer(minLength: 48)
            } else {
                assistantAvatar
            }

            content

            if message.sender == .user {
                userAvatar
            } else {
                Spacer(minLength: 48)
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
        .scaleEffect(message.animateAsNew && appeared ? 1 : (message.animateAsNew ? 0.95 : 1))
        .onAppear {
            if message.animateAsNew {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.64)) {
                    appeared = true
                }
            } else {
                withAnimation(.easeOut(duration: 0.25)) {
                    appeared = true
                }
            }
        }
    }

    private var userAvatar: some View {
        UserAvatarView(photoURL: userPhotoURL, size: 32)
    }

    private var assistantAvatar: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            AppTheme.tertiaryContainer.opacity(0.5),
                            AppTheme.primaryContainer.opacity(0.4),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: "sparkles")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(AppTheme.primary.opacity(0.8))
        }
        .frame(width: 32, height: 32)
        .overlay {
            Circle()
                .stroke(.white.opacity(0.25), lineWidth: 1)
        }
    }

    private var content: some View {
        VStack(alignment: message.sender == .user ? .trailing : .leading, spacing: 8) {
            bubbleText

            if !message.quickReplies.isEmpty {
                quickReplyButtons
            }

            Text("\(message.sender.displayName) • \(message.relativeTimeLabel)")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.4))
                .padding(message.sender == .user ? .trailing : .leading, 4)
        }
        .frame(maxWidth: .infinity, alignment: message.sender == .user ? .trailing : .leading)
    }

    private var bubbleText: some View {
        Text(message.text)
            .font(.title3.weight(.light))
            .foregroundStyle(AppTheme.onSurface)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .background { bubbleBackground }
    }

    @ViewBuilder
    private var bubbleBackground: some View {
        switch message.sender {
        case .assistant:
            ZStack {
                assistantBubbleShape
                    .fill(.ultraThinMaterial)
                assistantBubbleShape
                    .fill(
                        LinearGradient(
                            colors: [
                                AppTheme.tertiaryContainer.opacity(0.2),
                                AppTheme.primaryContainer.opacity(0.15)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                assistantBubbleShape
                    .stroke(.white.opacity(0.2), lineWidth: 1)
            }
            .shadow(color: AppTheme.primary.opacity(0.04), radius: 15, y: 10)
        case .user:
            userBubbleShape
                .fill(.ultraThinMaterial)
                .overlay {
                    userBubbleShape
                        .stroke(.white.opacity(0.4), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
        }
    }

    private var assistantBubbleShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 16,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 16,
            topTrailingRadius: 16,
            style: .continuous
        )
    }

    private var userBubbleShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 16,
            bottomLeadingRadius: 16,
            bottomTrailingRadius: 0,
            topTrailingRadius: 16,
            style: .continuous
        )
    }

    private var quickReplyButtons: some View {
        HStack(spacing: 8) {
            ForEach(message.quickReplies, id: \.self) { reply in
                Button {
                    onQuickReply?(reply)
                } label: {
                    Text(reply)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.primary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background {
                            Capsule()
                                .fill(.white.opacity(0.2))
                                .overlay {
                                    Capsule()
                                        .stroke(.white.opacity(0.4), lineWidth: 1)
                                }
                        }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview("AI") {
    ChatBubbleView(message: ChatPreviewData.messages[0])
        .padding()
}

#Preview("User") {
    ChatBubbleView(message: ChatPreviewData.messages[1])
        .padding()
}
