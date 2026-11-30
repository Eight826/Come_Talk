//
//  RegisterView.swift
//  Come_Talk
//
//  註冊只需 Email 與密碼；個人資料在登入後的「完成個人資料」分步填寫。
//

import SwiftUI

struct RegisterView: View {
    @Bindable var viewModel: AuthViewModel

    private enum Field { case email, password, confirm }
    @FocusState private var focus: Field?

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xl) {
            Button {
                viewModel.switchMode(to: .login)
            } label: {
                Label("登入", systemImage: "chevron.left")
                    .font(AppFont.body)
                    .foregroundStyle(AppTheme.accent)
                    .frame(minHeight: AppSpacing.minTouch)
            }
            .accessibilityLabel("返回登入")

            VStack(alignment: .leading, spacing: AppSpacing.s) {
                Text("建立帳號")
                    .font(AppFont.largeTitle)
                    .foregroundStyle(AppTheme.label)
                    .accessibilityAddTraits(.isHeader)
                Text("只要 Email 和密碼，其他的之後再慢慢填")
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }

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

                VStack(alignment: .leading, spacing: AppSpacing.s) {
                    GlassTextField(
                        title: "密碼",
                        placeholder: "至少 6 個字元",
                        text: $viewModel.password,
                        focus: $focus,
                        field: .password,
                        isSecure: true,
                        textContentType: .newPassword,
                        onSubmit: { focus = .confirm }
                    )

                    PasswordStrengthMeter(strength: viewModel.passwordStrength, isEmpty: viewModel.password.isEmpty)
                }

                GlassTextField(
                    title: "確認密碼",
                    placeholder: "再輸入一次",
                    text: $viewModel.confirmPassword,
                    focus: $focus,
                    field: .confirm,
                    isSecure: true,
                    textContentType: .newPassword,
                    submitLabel: .done,
                    onSubmit: submit
                )

                AuthMessageView(errorMessage: viewModel.errorMessage, infoMessage: viewModel.infoMessage)

                PrimaryCapsuleButton(title: "建立帳號", isLoading: viewModel.isLoading, action: submit)
            }
            .padding(AppSpacing.xl)
            .glassSurface(cornerRadius: AppRadius.sheet)
        }
    }

    private func submit() {
        focus = nil
        Task { await viewModel.submit() }
    }
}

private struct PasswordStrengthMeter: View {
    /// 0...3
    let strength: Int
    let isEmpty: Bool

    private var label: String {
        switch strength {
        case 0, 1: "太短"
        case 2: "普通"
        default: "強"
        }
    }

    private var tint: Color {
        switch strength {
        case 0, 1: Color(hex: 0xFB923C)
        case 2: AppTheme.tertiary
        default: AppTheme.primary
        }
    }

    var body: some View {
        HStack(spacing: AppSpacing.s) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(index < strength ? tint : AppTheme.separator)
                    .frame(height: 4)
            }
            Text(isEmpty ? " " : label)
                .font(AppFont.footnote)
                .foregroundStyle(AppTheme.secondaryLabel)
                .frame(width: 32, alignment: .trailing)
        }
        .padding(.horizontal, 4)
        .animation(AppMotion.press, value: strength)
        .accessibilityElement()
        .accessibilityLabel("密碼強度")
        .accessibilityValue(isEmpty ? "未輸入" : label)
    }
}
