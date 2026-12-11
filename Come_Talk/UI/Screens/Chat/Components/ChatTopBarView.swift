//
//  ChatTopBarView.swift
//  Come_Talk
//
//  聊天頂部列 — 關閉、陪伴者、求助資源、統整。
//

import SwiftUI

struct ChatTopBarView: View {
    var isSummarizing: Bool = false
    var canSummarize: Bool = true
    var onSummarize: () -> Void = {}
    var onShowHelpResources: () -> Void = {}
    var onDismiss: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.s) {
            CircleIconButton(systemImage: "chevron.left", accessibilityLabel: "返回小島", tint: IslandStyle.muted, action: onDismiss)

            HStack(spacing: 10) {
                CompanionAvatarView(size: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(AppTheme.assistantName)
                        .font(AppFont.headline)
                        .foregroundStyle(IslandStyle.ink)
                    Text("陪你慢慢說")
                        .font(AppFont.footnote)
                        .foregroundStyle(IslandStyle.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 4)
            .accessibilityElement(children: .combine)

            CircleIconButton(systemImage: "lifepreserver", accessibilityLabel: "求助資源", tint: AppTheme.secondary, action: onShowHelpResources)
                .tutorialTarget(.chatHelp)

            Button(action: onSummarize) {
                Group {
                    if isSummarizing {
                        ProgressView().tint(.white)
                    } else {
                        Text("統整")
                            .font(AppFont.subheadline.weight(.semibold))
                    }
                }
                .foregroundStyle(.white)
                .frame(minWidth: 64, minHeight: AppSpacing.minTouch)
                .background(Capsule().fill(IslandStyle.button))
                .contentShape(Capsule())
            }
            .buttonStyle(PressableButtonStyle(scale: 0.94))
            .disabled(!canSummarize || isSummarizing)
            .opacity(canSummarize || isSummarizing ? 1 : 0.45)
            .accessibilityLabel("統整這次對話")
            .tutorialTarget(.chatSummarize)
        }
        .padding(.horizontal, AppSpacing.l)
        .padding(.vertical, AppSpacing.s)
        .background {
            Rectangle()
                .fill(IslandStyle.paper)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(AppTheme.separator).frame(height: 0.5)
                }
                .ignoresSafeArea(edges: .top)
        }
    }
}

#Preview {
    VStack {
        ChatTopBarView(onDismiss: {})
        Spacer()
    }
    .background(AmbientOrbBackground())
}
