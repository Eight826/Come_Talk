//
//  ChatBackgroundView.swift
//  Come_Talk
//
//  聊天視窗背景 — 延續首頁粉紫→淡橘溫暖漸層。
//

import SwiftUI

struct ChatBackgroundView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0xE4F0FA),
                    Color(hex: 0xE8DCF8),
                    Color(hex: 0xFFE6CC)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: 0xC4B0E8).opacity(0.16))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: -80, y: -120)

            Circle()
                .fill(Color(hex: 0xFFD4B8).opacity(0.18))
                .frame(width: 240, height: 240)
                .blur(radius: 80)
                .offset(x: 120, y: 200)

            Circle()
                .fill(Color(hex: 0xF8E8F0).opacity(0.22))
                .frame(width: 140, height: 140)
                .blur(radius: 70)
                .offset(x: 100, y: -40)
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    ChatBackgroundView()
}
