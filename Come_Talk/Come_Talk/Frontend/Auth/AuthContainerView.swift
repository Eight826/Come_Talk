//
//  AuthContainerView.swift
//  Come_Talk
//

import SwiftUI

struct AuthContainerView: View {
    @State private var viewModel = AuthViewModel()

    private var authEnvironment: HomeEnvironment {
        HomeEnvironment(weather: .sunny, timeOfDay: .day)
    }

    var body: some View {
        ZStack {
            HomeBackgroundView(environment: authEnvironment, useDreamyStyle: true)

            ScrollView {
                VStack(spacing: 60) {
                    VStack(spacing: 8) {
                        Text("Come Talk")
                            .font(.system(size: 32, weight: .light, design: .serif))
                            .foregroundStyle(AppTheme.onSurface)

                        if viewModel.mode == .register {
                            Text("THE WEIGHTLESS SANCTUARY")
                                .font(.caption.weight(.heavy))
                                .tracking(AppTheme.headerTracking)
                                .textCase(.uppercase)
                                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.35))
                        }

                        Text(viewModel.mode == .login ? "歡迎" : "建立你的空間")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.onSurfaceVariant)
                    }
                    .padding(.top, 40)

                    Group {
                        switch viewModel.mode {
                        case .login:
                            LoginView(viewModel: viewModel)
                        case .register:
                            RegisterView(viewModel: viewModel)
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

#Preview {
    AuthContainerView()
}
