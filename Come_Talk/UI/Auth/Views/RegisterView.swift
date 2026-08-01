//
//  RegisterView.swift
//  Come_Talk
//

import SwiftUI

struct RegisterView: View {
    @Bindable var viewModel: AuthViewModel

    var body: some View {
        AuthGlassCard {
            VStack(spacing: 20) {
                AuthAgePicker(
                    title: "年紀",
                    selection: $viewModel.selectedAge
                )

                AuthGenderPicker(
                    title: "性別",
                    selection: $viewModel.selectedGender
                )

                AuthFormField(
                    title: "暱稱",
                    placeholder: "你想怎麼被稱呼？",
                    text: $viewModel.displayName
                )

                AuthReasonPicker(
                    title: "為何想要用這一款軟體？",
                    selection: $viewModel.selectedReason,
                    otherText: $viewModel.reasonOtherText
                )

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
                    textContentType: .newPassword
                )

                AuthFormField(
                    title: "確認密碼",
                    placeholder: "再次輸入密碼",
                    text: $viewModel.confirmPassword,
                    isSecure: true,
                    textContentType: .newPassword
                )

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                AuthPrimaryButton(
                    title: "註冊",
                    isLoading: viewModel.isLoading
                ) {
                    Task { await viewModel.submit() }
                }

                Button {
                    viewModel.switchMode(to: .login)
                } label: {
                    Text("已有帳號？返回登入")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(AppTheme.secondary)
                }
                .padding(.top, 4)
            }
        }
    }
}
