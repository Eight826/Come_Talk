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
                        .foregroundStyle(AppTheme.primaryDim)
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 48)
            .padding(.bottom, 120)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { profileBackground }
        .task {
            await viewModel.loadProfile(
                userId: session.userId,
                currentUser: session.currentUser
            )
        }
    }

    // MARK: - Background

    private var profileBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0xE4F0FA),
                    Color(hex: 0xE8DCF8),
                    Color(hex: 0xFFE6CC)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: 0xC4B0E8).opacity(0.14))
                .frame(width: 260, height: 260)
                .blur(radius: 70)
                .offset(x: -90, y: -140)

            Circle()
                .fill(Color(hex: 0xFFD4B8).opacity(0.16))
                .frame(width: 220, height: 220)
                .blur(radius: 70)
                .offset(x: 110, y: 220)
        }
        .allowsHitTesting(false)
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 16) {
            UserAvatarView(
                photoURL: viewModel.photoURL(currentUser: session.currentUser),
                size: 88,
                showsBrandFrame: true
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

    // MARK: - Profile Card

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            profileRow(title: "暱稱", value: viewModel.displayNameText)
            softDivider
            profileRow(title: "年紀", value: viewModel.ageText)
            softDivider
            profileRow(title: "性別", value: viewModel.genderText)
            softDivider
            reasonRow
            softDivider
            profileRow(title: "Email", value: viewModel.emailText(currentUser: session.currentUser))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { glassCardBackground(cornerRadius: 22) }
    }

    private var reasonRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xE888A8))
                Text("使用原因")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.75))
            }

            Text(viewModel.reasonText)
                .font(.system(size: 16))
                .foregroundStyle(AppTheme.onSurface)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: 0xFCE8F0).opacity(0.72))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color(hex: 0xF5C0D4).opacity(0.45), lineWidth: 1)
                }
        }
        .padding(.vertical, 10)
    }

    private var softDivider: some View {
        Rectangle()
            .fill(Color(hex: 0xE8DCF8).opacity(0.55))
            .frame(height: 1)
            .padding(.vertical, 2)
    }

    private func profileRow(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))
            Text(value)
                .font(.system(size: 16))
                .foregroundStyle(AppTheme.onSurface)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Appearance

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("外觀主題")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.7))

            HStack(spacing: 8) {
                ForEach(AppAppearanceMode.allCases) { option in
                    appearanceChip(option: option)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { glassCardBackground(cornerRadius: 22) }
    }

    private func appearanceChip(option: AppAppearanceMode) -> some View {
        let isSelected = appearance.mode == option

        return Button {
            appearance.mode = option
        } label: {
            Text(option.label)
                .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            isSelected
                                ? Color.white.opacity(0.72)
                                : Color.white.opacity(0.32)
                        )
                        .overlay {
                            Capsule(style: .continuous)
                                .stroke(
                                    isSelected
                                        ? LinearGradient(
                                            colors: [Color(hex: 0xF472B6), Color(hex: 0xFB923C)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                        : LinearGradient(
                                            colors: [Color.white.opacity(0.5), Color.white.opacity(0.35)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        ),
                                    lineWidth: isSelected ? 1.8 : 1
                                )
                        }
                        .shadow(
                            color: isSelected ? AppTheme.primary.opacity(0.12) : .clear,
                            radius: 6,
                            y: 2
                        )
                }
                .foregroundStyle(
                    isSelected
                        ? AppTheme.primaryDim
                        : AppTheme.onSurfaceVariant.opacity(0.7)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Sign Out

    private var signOutButton: some View {
        Button {
            viewModel.signOut()
        } label: {
            HStack(spacing: 8) {
                if viewModel.isSigningOut {
                    ProgressView()
                        .tint(Color(hex: 0xB85C6E))
                }
                Text("登出")
                    .font(.system(size: 16, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(Color(hex: 0x9A4A5C))
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(hex: 0xF5D6DC).opacity(0.78))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color(hex: 0xE8A8B4).opacity(0.55), lineWidth: 1)
                    }
                    .shadow(color: Color(hex: 0x9A4A5C).opacity(0.1), radius: 10, y: 4)
            }
        }
        .disabled(viewModel.isSigningOut)
        .buttonStyle(.plain)
    }

    // MARK: - Shared Card Chrome

    private func glassCardBackground(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.ultraThinMaterial)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.78))
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.55), lineWidth: 1)
            }
            .shadow(color: AppTheme.primary.opacity(0.06), radius: 14, y: 5)
    }
}

#Preview {
    ProfileView()
        .environment(SessionManager())
        .environment(AppearanceManager())
}
