//
//  AuthContainerView.swift
//  Come_Talk
//

import SwiftUI

struct AuthContainerView: View {
    @State private var viewModel = AuthViewModel()

    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)

            ScrollView {
                Group {
                    switch viewModel.mode {
                    case .login:
                        VStack(spacing: 0) {
                            VStack(spacing: AppSpacing.s) {
                                ComeTalkBrandTitle(size: 40)
                                Text("把心事放在小島上，慢慢說")
                                    .font(AppFont.subheadline)
                                    .foregroundStyle(AppTheme.secondaryLabel)
                            }
                            .padding(.top, 36)

                            AuthIslandHeroView(height: 200)

                            LoginView(viewModel: viewModel)
                        }
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                    case .register:
                        RegisterView(viewModel: viewModel)
                            .padding(.top, AppSpacing.s)
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .trailing).combined(with: .opacity)
                            ))
                    }
                }
                .padding(.horizontal, AppSpacing.page)
                .padding(.bottom, 32)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .animation(AppMotion.standard, value: viewModel.mode)
        .animation(AppMotion.standard, value: viewModel.errorMessage)
        .animation(AppMotion.standard, value: viewModel.infoMessage)
    }
}

#Preview {
    AuthContainerView()
}
