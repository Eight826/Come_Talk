//
//  AuthSocialButton.swift
//  Come_Talk
//

import SwiftUI

enum AuthSocialProvider {
    case google
    case apple

    var title: String {
        switch self {
        case .google: "使用 Google 登入"
        case .apple: "使用 Apple 登入"
        }
    }

    var iconName: String {
        switch self {
        case .google: "g.circle.fill"
        case .apple: "apple.logo"
        }
    }
}

struct AuthSocialButton: View {
    let provider: AuthSocialProvider
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: provider.iconName)
                    .font(.system(size: 18, weight: .medium))
                Text(provider.title)
                    .font(.system(size: 15, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(AppTheme.onSurface)
            .background(AppTheme.surfaceContainerLowest)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AppTheme.primary.opacity(0.12), lineWidth: 1)
            }
        }
        .disabled(isLoading)
        .opacity(isLoading ? 0.7 : 1)
    }
}

struct AuthDivider: View {
    var body: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(AppTheme.onSurfaceVariant.opacity(0.15))
                .frame(height: 1)
            Text("或")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.6))
            Rectangle()
                .fill(AppTheme.onSurfaceVariant.opacity(0.15))
                .frame(height: 1)
        }
    }
}
