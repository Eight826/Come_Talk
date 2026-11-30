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
        HStack(alignment: .bottom, spacing: AppSpacing.s) {
            if message.sender == .user {
                Spacer(minLength: 56)
            } else {
                CompanionAvatarView(size: 30)
            }

            content

            if message.sender == .assistant {
                Spacer(minLength: 40)
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
        .onAppear {
            withAnimation(message.animateAsNew ? .spring(response: 0.35, dampingFraction: 0.8) : .easeOut(duration: 0.2)) {
                appeared = true
            }
        }
    }

    private var isUser: Bool { message.sender == .user }

    private var content: some View {
        VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
            Text(message.text)
                .font(AppFont.body)
                .foregroundStyle(isUser ? .white : AppTheme.label)
                .multilineTextAlignment(.leading)
                .textSelection(.enabled)
                .padding(.horizontal, 15)
                .padding(.vertical, 11)
                .background { bubbleBackground }

            if !message.quickReplies.isEmpty {
                quickReplyButtons
            }

            Text(message.relativeTimeLabel)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryLabel.opacity(0.8))
                .padding(.horizontal, 6)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(message.sender.displayName)：\(message.text)")
    }

    @ViewBuilder
    private var bubbleBackground: some View {
        if isUser {
            bubbleShape
                .fill(
                    LinearGradient(
                        colors: [AppTheme.primary, AppTheme.primaryDim],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: AppTheme.primary.opacity(0.18), radius: 8, y: 4)
        } else {
            bubbleShape
                .fill(.ultraThinMaterial)
                .overlay(bubbleShape.fill(Color(light: 0xFFFFFF, dark: 0x24203C, lightAlpha: 0.55, darkAlpha: 0.45)))
                .overlay(bubbleShape.strokeBorder(Color(light: 0xFFFFFF, dark: 0xFFFFFF, lightAlpha: 0.7, darkAlpha: 0.1), lineWidth: 1))
        }
    }

    /// 靠近說話者的那一角收小，像 iMessage
    private var bubbleShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 20,
            bottomLeadingRadius: isUser ? 20 : 6,
            bottomTrailingRadius: isUser ? 6 : 20,
            topTrailingRadius: 20,
            style: .continuous
        )
    }

    private var quickReplyButtons: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.s) {
                ForEach(message.quickReplies, id: \.self) { reply in
                    Button {
                        onQuickReply?(reply)
                    } label: {
                        Text(reply)
                            .font(AppFont.subheadline)
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .glassSurface(cornerRadius: 18, shadow: false)
                    }
                    .buttonStyle(PressableButtonStyle(scale: 0.95))
                }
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
