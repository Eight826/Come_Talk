//
//  AuthGlassCard.swift
//  Come_Talk
//

import SwiftUI

struct AuthGlassCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.white.opacity(0.45), lineWidth: 1)
                    }
                    .shadow(color: AppTheme.primary.opacity(0.08), radius: 18, y: 8)
            }
    }
}
