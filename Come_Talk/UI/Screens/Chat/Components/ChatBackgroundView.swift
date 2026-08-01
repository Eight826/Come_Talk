//
//  ChatBackgroundView.swift
//  Come_Talk
//
//  聊天視窗大氣背景 — 對應 HTML orb-glow 光暈。
//

import SwiftUI

struct ChatBackgroundView: View {
    var body: some View {
        ZStack {
            AppTheme.surface
                .ignoresSafeArea()

            Circle()
                .fill(AppTheme.primary.opacity(0.2))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: -80, y: -120)

            Circle()
                .fill(AppTheme.tertiary.opacity(0.2))
                .frame(width: 240, height: 240)
                .blur(radius: 80)
                .offset(x: 120, y: 200)

            Circle()
                .fill(AppTheme.secondaryContainer.opacity(0.1))
                .frame(width: 140, height: 140)
                .blur(radius: 80)
                .offset(x: 100, y: -40)
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    ChatBackgroundView()
}
