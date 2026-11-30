//
//  ChatTypingIndicatorView.swift
//  Come_Talk
//
//  陪伴者正在輸入 — 頭像旁的玻璃氣泡與依序閃爍的點。
//

import SwiftUI

struct ChatTypingIndicatorView: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: AppSpacing.s) {
            CompanionAvatarView(size: 30)
            LoadingDots()
                .padding(.horizontal, 16)
                .frame(height: 40)
                .glassSurface(cornerRadius: 20, shadow: false)
            Spacer(minLength: 0)
        }
        .accessibilityElement()
        .accessibilityLabel("\(AppTheme.assistantName) 正在輸入")
    }
}

#Preview {
    ChatTypingIndicatorView()
        .padding()
        .background(AmbientOrbBackground())
}
