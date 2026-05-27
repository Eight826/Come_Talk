//
//  LoginView.swift
//  Come_Talk
//

import SwiftUI

struct LoginView: View {
    @Bindable var viewModel: AuthViewModel

    var body: some View {
        AuthGlassCard {
            VStack(spacing: 20) {
                AuthFormField(
                    title: "Email",
                    placeholder: "your@email.com",
                    text: $viewModel.email,
                    textContentType: .emailAddress,
                    keyboardType: .emailAddress
                )

                AuthFormField(
                    title: "密碼",
                    placeholder: "至少 6 個字元",
                    text: $viewModel.password,
                    isSecure: true,
                    textContentType: .password
                )

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                AuthPrimaryButton(
                    title: "登入",
                    isLoading: viewModel.isLoading
                ) {
                    Task { await viewModel.submit() }
                }

                AuthDivider()

                AuthSocialButton(
                    provider: .google,
                    isLoading: viewModel.isLoading
                ) {
                    Task { await viewModel.signInWithGoogle() }
                }

                AuthSocialButton(
                    provider: .apple,
                    isLoading: viewModel.isLoading
                ) {
                    Task { await viewModel.signInWithApple() }
                }

                Button {
                    viewModel.switchMode(to: .register)
                } label: {
                    Text("還沒有帳號？立即註冊")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppTheme.secondary)
                }
                .padding(.top, 4)
            }
        }
    }
}
