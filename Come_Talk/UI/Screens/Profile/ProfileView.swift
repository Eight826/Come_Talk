//
//  ProfileView.swift
//  Come_Talk
//
//  Profile 分頁 — 使用者資訊與登出。
//

import SwiftUI

struct ProfileView: View {
    @Environment(SessionManager.self) private var session
    @Environment(AppearanceManager.self) private var appearance

    @State private var viewModel = ProfileViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header

                if viewModel.isLoading {
                    ProgressView()
                        .tint(AppTheme.primary)
                        .padding(.top, 40)
                } else {
                    profileCard
                    appearanceCard
                    signOutButton
                }

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 13))
                        .foregroundStyle(AppTheme.primary)
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 48)
            .padding(.bottom, 120)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.surface)
        .task {
            await viewModel.loadProfile(
                userId: session.userId,
                currentUser: session.currentUser
            )
        }
    }

    private var header: some View {
        VStack(spacing: 16) {
            UserAvatarView(
                photoURL: viewModel.photoURL(currentUser: session.currentUser),
                size: 88
            )

            VStack(spacing: 8) {
                Text("個人")
                    .font(.system(size: 28, weight: .light, design: .serif))
                    .foregroundStyle(AppTheme.onSurface)
                Text("你的 Come Talk 帳號")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.onSurfaceVariant)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            profileRow(title: "暱稱", value: viewModel.displayNameText)
            Divider().opacity(0.3)
            profileRow(title: "年紀", value: viewModel.ageText)
            Divider().opacity(0.3)
            profileRow(title: "性別", value: viewModel.genderText)
            Divider().opacity(0.3)
            profileRow(title: "使用原因", value: viewModel.reasonText)
            Divider().opacity(0.3)
            profileRow(title: "Email", value: viewModel.emailText(currentUser: session.currentUser))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surfaceContainerLowest)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppTheme.primary.opacity(0.1), lineWidth: 1)
        }
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("外觀主題")
                .font(.system(size: 11, weight: .medium))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))

            HStack(spacing: 8) {
                ForEach(AppAppearanceMode.allCases) { option in
                    appearanceChip(option: option)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surfaceContainerLowest)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppTheme.primary.opacity(0.1), lineWidth: 1)
        }
    }

    private func appearanceChip(option: AppAppearanceMode) -> some View {
        let isSelected = appearance.mode == option

        return Button {
            appearance.mode = option
        } label: {
            Text(option.label)
                .font(.system(size: 13, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background {
                    Capsule()
                        .fill(isSelected ? AppTheme.primary.opacity(0.2) : Color.gray.opacity(0.1))
                }
                .overlay {
                    Capsule()
                        .stroke(isSelected ? AppTheme.primary : Color.clear, lineWidth: 1.5)
                }
                .foregroundStyle(isSelected ? AppTheme.primary : AppTheme.onSurfaceVariant)
        }
        .buttonStyle(.plain)
    }

    private var signOutButton: some View {
        Button {
            viewModel.signOut()
        } label: {
            HStack {
                if viewModel.isSigningOut {
                    ProgressView()
                        .tint(AppTheme.primary)
                }
                Text("登出")
                    .font(.system(size: 16, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(AppTheme.primary)
            .background(AppTheme.primary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .disabled(viewModel.isSigningOut)
    }

    private func profileRow(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))
            Text(value)
                .font(.system(size: 16))
                .foregroundStyle(AppTheme.onSurface)
        }
    }
}

#Preview {
    ProfileView()
        .environment(SessionManager())
        .environment(AppearanceManager())
}
