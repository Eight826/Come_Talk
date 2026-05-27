//
//  ProfileView.swift
//  Come_Talk
//
//  Profile 分頁 — 使用者資訊與登出。
//

import FirebaseAuth
import SwiftUI

struct ProfileView: View {
    @Environment(SessionManager.self) private var session
    @Environment(AppearanceManager.self) private var appearance

    @State private var profile: UserProfile?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var isSigningOut = false

    private let userRepository = UserRepository()
    private let authService = AuthService()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header

                if isLoading {
                    ProgressView()
                        .tint(AppTheme.primary)
                        .padding(.top, 40)
                } else {
                    profileCard
                    appearanceCard
                    signOutButton
                }

                if let errorMessage {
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
            await loadProfile()
        }
    }

    private var header: some View {
        VStack(spacing: 16) {
            UserAvatarView(
                photoURL: profile?.photoURL ?? session.currentUser?.photoURL?.absoluteString,
                size: 88
            )

            VStack(spacing: 8) {
                Text("Profile")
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
            profileRow(title: "暱稱", value: displayNameText)
            Divider().opacity(0.3)
            profileRow(title: "年紀", value: ageText)
            Divider().opacity(0.3)
            profileRow(title: "性別", value: genderText)
            Divider().opacity(0.3)
            profileRow(title: "使用原因", value: reasonText)
            Divider().opacity(0.3)
            profileRow(title: "Email", value: emailText)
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
            signOut()
        } label: {
            HStack {
                if isSigningOut {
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
        .disabled(isSigningOut)
    }

    private var displayNameText: String {
        if let name = profile?.displayName, !name.isEmpty { return name }
        return "尚未設定"
    }

    private var ageText: String {
        if let age = profile?.age { return "\(age) 歲" }
        return "尚未設定"
    }

    private var genderText: String {
        if let label = profile?.genderLabel { return label }
        return "尚未設定"
    }

    private var reasonText: String {
        if let reason = profile?.reasonForUse, !reason.isEmpty { return reason }
        return "尚未設定"
    }

    private var emailText: String {
        profile?.email ?? session.currentUser?.email ?? "—"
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

    private func loadProfile() async {
        guard let userId = session.userId else {
            isLoading = false
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            profile = try await userRepository.fetchProfile(userId: userId)
            if profile == nil, let email = session.currentUser?.email {
                profile = UserProfile(email: email)
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    private func signOut() {
        isSigningOut = true
        errorMessage = nil
        do {
            try authService.signOut()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
        isSigningOut = false
    }
}

#Preview {
    ProfileView()
        .environment(SessionManager())
        .environment(AppearanceManager())
}
