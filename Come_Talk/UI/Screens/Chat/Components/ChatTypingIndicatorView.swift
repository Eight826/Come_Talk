//
//  ChatTypingIndicatorView.swift
//  Come_Talk
//
//  AI 正在輸入指示器 — 對應 HTML typing-dot 動畫。
//

import SwiftUI

struct ChatTypingIndicatorView: View {
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(AppTheme.primary.opacity(0.4))
                    .frame(width: 6, height: 6)
                    .opacity(pulseOpacity(for: index))
            }
        }
        .padding(.leading, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(0.6)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private func pulseOpacity(for index: Int) -> Double {
        guard pulse else { return 0.3 }
        switch index {
        case 0: return 1.0
        case 1: return 0.6
        default: return 0.3
        }
    }
}

#Preview {
    ChatTypingIndicatorView()
        .padding()
}
