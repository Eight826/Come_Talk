//
//  ProfileView.swift
//  Come_Talk
//
//  個人分頁 — 仿「設定」的分組列表：個人資料、外觀、支援、登出。
//

import SwiftUI

struct ProfileView: View {
    var isActive: Bool = true
    /// 「重新觀看教學」
    var onReplayTutorial: () -> Void = {}

    @Environment(SessionManager.self) private var session
    @Environment(AppearanceManager.self) private var appearance

    @State private var viewModel = ProfileViewModel()
    @State private var showHelpResources = false
    @State private var confirmSignOut = false
    @State private var showEditProfile = false
    @State private var showAbout = false

    var body: some View {
        ZStack {
            AmbientOrbBackground(isActive: isActive)

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xxl) {
                    Text("個人")
                        .font(AppFont.largeTitle)
                        .foregroundStyle(AppTheme.label)
                        .accessibilityAddTraits(.isHeader)

                    identityCard
                        .tutorialTarget(.profileIdentity)

                    if viewModel.isLoading {
                        ProgressView()
                            .tint(AppTheme.primary)
                            .frame(maxWidth: .infinity)
                    } else {
                        group(title: "個人資料") {
                            row(title: "年紀", value: viewModel.ageText)
                            divider
                            row(title: "性別", value: viewModel.genderText)
                            divider
                            reasonRow
                        }
                    }

                    appearanceGroup

                    group(title: "支援") {
                        linkRow(title: "求助資源", systemImage: "lifepreserver.fill", tint: AppTheme.secondary) {
                            showHelpResources = true
                        }
                        divider
                        linkRow(title: "重新觀看教學", systemImage: "sparkles", tint: AppTheme.tertiary, action: onReplayTutorial)
                            .tutorialTarget(.profileReplay)
                        divider
                        linkRow(title: "關於 Come Talk", systemImage: "info", tint: AppTheme.secondaryLabel) {
                            showAbout = true
                        }
                    }

                    VStack(spacing: AppSpacing.s) {
                        Button {
                            confirmSignOut = true
                        } label: {
                            HStack(spacing: AppSpacing.s) {
                                if viewModel.isSigningOut {
                                    ProgressView().tint(AppTheme.destructive)
                                }
                                Text("登出")
                                    .font(AppFont.body)
                            }
                            .foregroundStyle(AppTheme.destructive)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .glassSurface(cornerRadius: AppRadius.card)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableButtonStyle(scale: 0.98))
                        .disabled(viewModel.isSigningOut)

                        if let errorMessage = viewModel.errorMessage {
                            Text(errorMessage)
                                .font(AppFont.footnote)
                                .foregroundStyle(AppTheme.destructive)
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.page)
                .padding(.top, AppSpacing.s)
                .padding(.bottom, AppSpacing.xxl)
            }
            .scrollIndicators(.hidden)
        }
        .task {
            await viewModel.loadProfile(userId: session.userId, currentUser: session.currentUser)
        }
        .sheet(isPresented: $showEditProfile) {
            if let userId = session.userId {
                ProfileCompletionView(
                    userId: userId,
                    isEditing: true,
                    onCancel: { showEditProfile = false },
                    onCompleted: {
                        showEditProfile = false
                        Task { await viewModel.loadProfile(userId: session.userId, currentUser: session.currentUser) }
                    }
                )
                .interactiveDismissDisabled()
            }
        }
        .sheet(isPresented: $showAbout) {
            AboutSheet()
        }
        .sheet(isPresented: $showHelpResources) {
            ChatHelpResourcesSheet(onClose: { showHelpResources = false })
        }
        .confirmationDialog("要登出嗎？", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("登出", role: .destructive) { viewModel.signOut() }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 外觀

    private var appearanceGroup: some View {
        @Bindable var appearance = appearance
        return group(title: "外觀") {
            Picker("外觀", selection: $appearance.mode) {
                ForEach(AppAppearanceMode.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .padding(AppSpacing.m)
        }
        .tutorialTarget(.profileAppearance)
    }

    // MARK: - 頭像卡

    private var identityCard: some View {
        HStack(spacing: AppSpacing.l) {
            UserAvatarView(
                photoURL: viewModel.photoURL(currentUser: session.currentUser),
                size: 64,
                showsBrandFrame: true
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.displayNameText)
                    .font(AppFont.title2)
                    .foregroundStyle(AppTheme.label)
                    .lineLimit(1)
                Text(viewModel.emailText(currentUser: session.currentUser))
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button("編輯") { showEditProfile = true }
                .font(AppFont.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
                .padding(.horizontal, AppSpacing.m)
                .frame(minHeight: 32)
                .background(Capsule().fill(AppTheme.primary.opacity(0.1)))
                .frame(minHeight: AppSpacing.minTouch)
                .accessibilityLabel("編輯個人資料")
        }
        .padding(AppSpacing.l)
        .glassSurface(cornerRadius: AppRadius.card)
    }

    // MARK: - 分組列表

    private func group<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.s) {
            SectionCaption(title: title)
            VStack(spacing: 0, content: content)
                .glassSurface(cornerRadius: AppRadius.card)
        }
    }

    private func linkRow(title: String, systemImage: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.m) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(tint))
                Text(title)
                    .font(AppFont.body)
                    .foregroundStyle(AppTheme.label)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.secondaryLabel.opacity(0.6))
            }
            .padding(.horizontal, AppSpacing.l)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.98))
    }

    private var divider: some View {
        Rectangle()
            .fill(AppTheme.separator)
            .frame(height: 1)
            .padding(.leading, AppSpacing.l)
    }

    private func row(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(AppFont.body)
                .foregroundStyle(AppTheme.label)
            Spacer(minLength: AppSpacing.m)
            Text(value)
                .font(AppFont.body)
                .foregroundStyle(AppTheme.secondaryLabel)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, AppSpacing.l)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
    }

    private var reasonRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("使用原因")
                .font(AppFont.body)
                .foregroundStyle(AppTheme.label)
            Text(viewModel.reasonText)
                .font(AppFont.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppSpacing.l)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 關於

private struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "版本 \(short)（\(build)）"
    }

    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)
            VStack(spacing: AppSpacing.l) {
                BreathingOrb(diameter: 88)
                    .frame(height: 130)
                ComeTalkBrandTitle(size: 34)
                Text(version)
                    .font(AppFont.footnote)
                    .foregroundStyle(AppTheme.secondaryLabel)
                Text("把心事放在小島上，慢慢說。\n\(AppTheme.assistantName) 是陪伴你的聊天夥伴，不能取代專業的心理諮商或醫療；需要幫助時，請使用「求助資源」。")
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, AppSpacing.xl)
                Spacer()
                PrimaryCapsuleButton(title: "完成") { dismiss() }
                    .padding(.horizontal, AppSpacing.page)
            }
            .padding(.top, AppSpacing.xxl)
            .padding(.bottom, AppSpacing.l)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(AppRadius.sheet)
    }
}

#Preview {
    ProfileView()
        .environment(SessionManager())
        .environment(AppearanceManager())
}
