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
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(AppTheme.primaryDim)
                    .frame(width: 40, height: 40)
                    .background {
                        Circle()
                            .fill(AppTheme.primary.opacity(0.1))
                    }
            }
            .buttonStyle(.plain)

            TextField("寫下此刻的感受…", text: $text, axis: .vertical)
                .font(.title3.weight(.regular))
                .foregroundStyle(AppTheme.onSurface)
                .lineLimit(1...4)

            Button(action: onSendTapped) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        AppTheme.primaryFixedDim,
                                        AppTheme.primary
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: AppTheme.primary.opacity(0.22), radius: 8, y: 4)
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
                .background {
                    Capsule()
                        .fill(Color.white.opacity(0.78))
                }
                .overlay {
                    Capsule()
                        .stroke(Color.white.opacity(0.55), lineWidth: 1)
                }
                .shadow(color: AppTheme.primary.opacity(0.06), radius: 14, y: 5)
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
