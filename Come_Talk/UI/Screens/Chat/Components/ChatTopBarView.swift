//
//  ChatTopBarView.swift
//  Come_Talk
//
//  聊天視窗頂部列 — 頭像、標題、求助資源、統整分析與關閉。
//

import SwiftUI

struct ChatTopBarView: View {
    var isSummarizing: Bool = false
    var canSummarize: Bool = true
    var onSummarize: () -> Void = {}
    var onShowHelpResources: () -> Void = {}
    var onDismiss: () -> Void

    var body: some View {
        HStack {
            HStack(spacing: 12) {
                CompanionAvatarView(size: 40)
                Text("Come,Talk")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color(hex: 0x701A75))
            }

            Spacer()

            HStack(spacing: 8) {
                Button(action: onShowHelpResources) {
                    Image(systemName: "lifepreserver")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color(hex: 0x701A75))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color(hex: 0x701A75).opacity(0.08)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("求助資源")

                Button(action: onSummarize) {
                    Group {
                        if isSummarizing {
                            ProgressView()
                                .tint(Color(hex: 0x701A75))
                        } else {
                            Text("統整分析")
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    .frame(minWidth: 72, minHeight: 36)
                    .foregroundStyle(Color(hex: 0x701A75))
                    .background(
                        Capsule()
                            .fill(Color(hex: 0x701A75).opacity(0.08))
                    )
                }
                .buttonStyle(.plain)
                .disabled(!canSummarize || isSummarizing)
                .accessibilityLabel("統整分析")

                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color(hex: 0x64748B))
                        .frame(width: 40, height: 40)
                        .background {
                            Circle()
                                .fill(Color.white.opacity(0.35))
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("關閉聊天")
            }
        }
        .padding(.horizontal, 24)
        .frame(height: 64)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .background {
                    Color.white.opacity(0.72)
                }
                .shadow(color: AppTheme.primary.opacity(0.06), radius: 14, y: 5)
        }
        .overlay(alignment: .bottom) {
            LinearGradient(
                colors: [.clear, Color(hex: 0xE8DCF8).opacity(0.35), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 1)
        }
    }
}

#Preview {
    VStack {
        ChatTopBarView(onDismiss: {})
        Spacer()
    }
}
