//
//  ProfileCompletionView.swift
//  Come_Talk
//

import SwiftUI

struct ProfileCompletionView: View {
    let userId: String
    var onCompleted: () -> Void

    @State private var viewModel: ProfileCompletionViewModel

    init(userId: String, onCompleted: @escaping () -> Void) {
        self.userId = userId
        self.onCompleted = onCompleted
        _viewModel = State(initialValue: ProfileCompletionViewModel(userId: userId))
    }

    private var authEnvironment: HomeEnvironment {
        HomeEnvironment(weather: .sunny, timeOfDay: .day)
    }

    var body: some View {
        ZStack {
            HomeBackgroundView(environment: authEnvironment, useDreamyStyle: true)

            ScrollView {
                VStack(spacing: 32) {
                    VStack(spacing: 8) {
                        Text("完成個人資料")
                            .font(.system(size: 32, weight: .light, design: .serif))
                            .foregroundStyle(AppTheme.onSurface)

                        Text("再幾個步驟，就能開始你的空間")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.onSurfaceVariant)
                    }
                    .padding(.top, 48)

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

                            if let error = viewModel.errorMessage {
                                Text(error)
                                    .font(.system(size: 13))
                                    .foregroundStyle(AppTheme.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            AuthPrimaryButton(
                                title: "開始使用",
                                isLoading: viewModel.isLoading
                            ) {
                                Task {
                                    if await viewModel.submit() {
                                        onCompleted()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
    }
}
