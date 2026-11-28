//
//  CompanionAvatarView.swift
//  Come_Talk
//
//  聊天用軟陶土吉祥物頭像 — 與首頁蛋／裝飾物同一美術規範。
//

import SwiftUI

/// 品牌專屬陪伴者圖騰：圓潤蛋形、啞光、無通用 AI 星芒符號。
struct CompanionAvatarView: View {
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0xFFE8D6).opacity(0.9),
                            Color(hex: 0xF8E8F0).opacity(0.85)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // 軟陶土蛋形主體
            Capsule(style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0xFCE4F2),
                            Color(hex: 0xF5B8D8),
                            Color(hex: 0xE888C0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.52, height: size * 0.66)
                .overlay {
                    // 啞光高光（手做陶感，非金屬光澤）
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.35))
                        .frame(width: size * 0.18, height: size * 0.22)
                        .offset(x: -size * 0.08, y: -size * 0.12)
                        .blur(radius: 0.5)
                }
                .overlay {
                    // 腮紅
                    HStack(spacing: size * 0.18) {
                        Ellipse()
                            .fill(Color(hex: 0xF472B6).opacity(0.35))
                            .frame(width: size * 0.1, height: size * 0.06)
                        Ellipse()
                            .fill(Color(hex: 0xF472B6).opacity(0.35))
                            .frame(width: size * 0.1, height: size * 0.06)
                    }
                    .offset(y: size * 0.06)
                }
                .overlay {
                    // 簡單點狀眼睛（陶偶感）
                    HStack(spacing: size * 0.14) {
                        Circle()
                            .fill(Color(hex: 0x3D2A40).opacity(0.75))
                            .frame(width: size * 0.055, height: size * 0.055)
                        Circle()
                            .fill(Color(hex: 0x3D2A40).opacity(0.75))
                            .frame(width: size * 0.055, height: size * 0.055)
                    }
                    .offset(y: -size * 0.02)
                }
                .shadow(color: Color(hex: 0xA02D70).opacity(0.12), radius: size * 0.06, y: size * 0.04)
        }
        .frame(width: size, height: size)
        .overlay {
            Circle()
                .stroke(Color.white.opacity(0.55), lineWidth: 1)
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 16) {
        CompanionAvatarView(size: 40)
        CompanionAvatarView(size: 32)
    }
    .padding()
    .background(AppTheme.surface)
}
