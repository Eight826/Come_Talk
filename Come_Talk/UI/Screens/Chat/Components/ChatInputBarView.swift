//
//  ChatInputBarView.swift
//  Come_Talk
//
//  聊天輸入列 — 麥克風、文字輸入與送出按鈕。
//

import SwiftUI

struct ChatInputBarView: View {
    @Binding var text: String
    var onVoiceTapped: () -> Void
    var onSendTapped: () -> Void

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onVoiceTapped) {
                Image(systemName: "mic.fill")
                    .font(.title2)
                    .foregroundStyle(AppTheme.primary)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)

            TextField("Type your feelings...", text: $text, axis: .vertical)
                .font(.title3.weight(.regular))
                .foregroundStyle(AppTheme.onSurface)
                .lineLimit(1...4)

            Button(action: onSendTapped) {
                Image(systemName: "arrow.up")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background {
                        Circle()
                            .fill(AppTheme.primary)
                            .shadow(color: AppTheme.primary.opacity(0.3), radius: 6, y: 4)
                    }
            }
            .buttonStyle(.plain)
            .opacity(canSend ? 1 : 0.5)
            .disabled(!canSend)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: 56)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay {
                    Capsule()
                        .stroke(.white.opacity(0.5), lineWidth: 1)
                }
                .shadow(color: AppTheme.tertiaryContainer.opacity(0.1), radius: 22, y: 8)
        }
    }
}

#Preview {
    @Previewable @State var text = ""

    ChatInputBarView(
        text: $text,
        onVoiceTapped: {},
        onSendTapped: {}
    )
    .padding()
}
