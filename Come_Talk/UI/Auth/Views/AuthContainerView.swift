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
                VStack(spacing: 0) {
                    brandHeader
                        .padding(.top, 52)
                        .padding(.bottom, 10)

                    AuthIslandHeroView(height: viewModel.mode == .login ? 220 : 180)
                        .frame(maxWidth: .infinity)

                    // 表單緊貼島嶼下方一點點
                    Group {
                        switch viewModel.mode {
                        case .login:
                            LoginView(viewModel: viewModel)
                        case .register:
                            RegisterView(viewModel: viewModel)
                        }
                    }
                    .padding(.top, 14)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 8) {
            ComeTalkBrandTitle(size: 36)
                .padding(.bottom, 2)

            if viewModel.mode == .register {
                Text("THE WEIGHTLESS SANCTUARY")
                    .font(.caption.weight(.heavy))
                    .tracking(AppTheme.headerTracking)
                    .textCase(.uppercase)
                    .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.35))
            }

            Text(viewModel.mode == .login ? "歡迎來到情緒島嶼，釋放你的所有煩惱" : "建立你的空間")
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(AppTheme.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
        }
    }
}

#Preview {
    AuthContainerView()
}
