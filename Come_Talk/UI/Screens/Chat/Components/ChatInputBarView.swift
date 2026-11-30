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
        HStack(alignment: .bottom, spacing: AppSpacing.s) {
            Button(action: onVoiceTapped) {
                Image(systemName: "mic.fill")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: AppSpacing.minTouch, height: AppSpacing.minTouch)
            }
            .buttonStyle(PressableButtonStyle(scale: 0.9))
            .accessibilityLabel("語音輸入")

            TextField("寫下此刻的感受…", text: $text, axis: .vertical)
                .font(AppFont.body)
                .foregroundStyle(AppTheme.label)
                .lineLimit(1...5)
                .padding(.vertical, 11)

            Button(action: onSendTapped) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(canSend ? AppTheme.primary : AppTheme.secondaryLabel.opacity(0.35)))
                    .frame(width: AppSpacing.minTouch, height: AppSpacing.minTouch)
            }
            .buttonStyle(PressableButtonStyle(scale: 0.9))
            .disabled(!canSend)
            .animation(AppMotion.press, value: canSend)
            .accessibilityLabel("送出")
        }
        .padding(.horizontal, 4)
        .glassSurface(cornerRadius: 26)
    }
}

#Preview {
    @Previewable @State var text = ""

    ChatInputBarView(text: $text, onVoiceTapped: {}, onSendTapped: {})
        .padding()
        .background(AmbientOrbBackground())
}
