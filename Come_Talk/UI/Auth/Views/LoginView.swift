//
//  LoginView.swift
//  Come_Talk
//

import SwiftUI

struct LoginView: View {
    @Bindable var viewModel: AuthViewModel

    private enum Field { case email, password }
    @FocusState private var focus: Field?

    var body: some View {
        VStack(spacing: AppSpacing.l) {
            VStack(spacing: AppSpacing.l) {
                GlassTextField(
                    title: "Email",
                    placeholder: "you@example.com",
                    text: $viewModel.email,
                    focus: $focus,
                    field: .email,
                    textContentType: .emailAddress,
                    keyboardType: .emailAddress,
                    onSubmit: { focus = .password }
                )

                VStack(alignment: .trailing, spacing: AppSpacing.xs) {
                    GlassTextField(
                        title: "密碼",
                        placeholder: "至少 6 個字元",
                        text: $viewModel.password,
                        focus: $focus,
                        field: .password,
                        isSecure: true,
                        textContentType: .password,
                        submitLabel: .go,
                        onSubmit: submit
                    )

                    Button("忘記密碼？") {
                        Task { await viewModel.sendPasswordReset() }
                    }
                    .font(AppFont.footnote.weight(.medium))
                    .foregroundStyle(AppTheme.secondary)
                    .frame(minHeight: AppSpacing.minTouch)
                    .disabled(viewModel.isLoading)
                }

                AuthMessageView(errorMessage: viewModel.errorMessage, infoMessage: viewModel.infoMessage)

                PrimaryCapsuleButton(title: "登入", isLoading: viewModel.isLoading, action: submit)
            }
            .padding(AppSpacing.xl)
            .glassSurface(cornerRadius: AppRadius.sheet)

            AuthDivider()
                .padding(.horizontal, AppSpacing.s)

            VStack(spacing: AppSpacing.m) {
                AuthSocialButton(provider: .apple, isLoading: viewModel.isLoading) {
                    Task { await viewModel.signInWithApple() }
                }
                AuthSocialButton(provider: .google, isLoading: viewModel.isLoading) {
                    Task { await viewModel.signInWithGoogle() }
                }
            }

            HStack(spacing: AppSpacing.xs) {
                Text("還沒有帳號？")
                    .foregroundStyle(AppTheme.secondaryLabel)
                Button("註冊") {
                    viewModel.switchMode(to: .register)
                }
                .fontWeight(.semibold)
                .foregroundStyle(AppTheme.accent)
            }
            .font(AppFont.subheadline)
            .frame(minHeight: AppSpacing.minTouch)
        }
    }

    private func submit() {
        focus = nil
        Task { await viewModel.submit() }
    }
}
