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
}

/// 第三方登入按鈕：Apple 依 HIG 使用黑底白字（深色模式反轉），Google 使用玻璃底
struct AuthSocialButton: View {
    let provider: AuthSocialProvider
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                icon
                Text(provider.title)
                    .font(AppFont.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(foreground)
            .background { background }
            .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isLoading)
        .opacity(isLoading ? 0.6 : 1)
    }

    @ViewBuilder
    private var icon: some View {
        switch provider {
        case .apple:
            Image(systemName: "apple.logo")
                .font(.system(size: 18, weight: .medium))
        case .google:
            Text("G")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(hex: 0x4285F4), Color(hex: 0xEA4335), Color(hex: 0xFBBC05), Color(hex: 0x34A853)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private var foreground: Color {
        switch provider {
        case .apple: Color(light: 0xFFFFFF, dark: 0x000000)
        case .google: AppTheme.label
        }
    }

    @ViewBuilder
    private var background: some View {
        switch provider {
        case .apple:
            Capsule().fill(Color(light: 0x000000, dark: 0xFFFFFF))
        case .google:
            Capsule().fill(.clear).glassSurface(cornerRadius: 25, shadow: false)
        }
    }
}

struct AuthDivider: View {
    var body: some View {
        HStack(spacing: 12) {
            Rectangle().fill(AppTheme.separator).frame(height: 1)
            Text("或")
                .font(AppFont.footnote)
                .foregroundStyle(AppTheme.secondaryLabel)
            Rectangle().fill(AppTheme.separator).frame(height: 1)
        }
        .accessibilityHidden(true)
    }
}

/// 表單下方的錯誤／提示訊息
struct AuthMessageView: View {
    let errorMessage: String?
    let infoMessage: String?

    var body: some View {
        if let message = errorMessage ?? infoMessage {
            let isError = errorMessage != nil
            Label(message, systemImage: isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                .font(AppFont.footnote)
                .foregroundStyle(isError ? AppTheme.destructive : AppTheme.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }
}
