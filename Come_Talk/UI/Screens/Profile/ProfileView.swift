//
//  ProfileView.swift
//  Come_Talk
//
//  個人分頁 — 仿「設定」的分組列表：個人資料、外觀、支援、登出。
//

import SwiftUI

struct ProfileView: View {
    var isActive: Bool = true

    @Environment(SessionManager.self) private var session
    @Environment(AppearanceManager.self) private var appearance

    @State private var viewModel = ProfileViewModel()
    @State private var showHelpResources = false
    @State private var confirmSignOut = false

    var body: some View {
        @Bindable var appearance = appearance

        ZStack {
            AmbientOrbBackground(isActive: isActive)

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xxl) {
                    Text("個人")
                        .font(AppFont.largeTitle)
                        .foregroundStyle(AppTheme.label)
                        .accessibilityAddTraits(.isHeader)

                    identityCard

                    if viewModel.isLoading {
                        ProgressView()
                            .tint(AppTheme.primary)
                            .frame(maxWidth: .infinity)
                    } else {
                        group(title: "個人資料") {
                            row(title: "暱稱", value: viewModel.displayNameText)
                            divider
                            row(title: "年紀", value: viewModel.ageText)
                            divider
                            row(title: "性別", value: viewModel.genderText)
                            divider
                            reasonRow
                        }
                    }

                    group(title: "外觀") {
                        Picker("外觀", selection: $appearance.mode) {
                            ForEach(AppAppearanceMode.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(AppSpacing.m)
                    }

                    group(title: "支援") {
                        Button {
                            showHelpResources = true
                        } label: {
                            HStack(spacing: AppSpacing.m) {
                                Image(systemName: "lifepreserver.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(AppTheme.secondary))
                                Text("求助資源")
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
        .sheet(isPresented: $showHelpResources) {
            ChatHelpResourcesSheet(onClose: { showHelpResources = false })
        }
        .confirmationDialog("要登出嗎？", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("登出", role: .destructive) { viewModel.signOut() }
            Button("取消", role: .cancel) {}
        }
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
            Spacer(minLength: 0)
        }
        .padding(AppSpacing.l)
        .glassSurface(cornerRadius: AppRadius.card)
        .accessibilityElement(children: .combine)
    }

    // MARK: - 分組列表

    private func group<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.s) {
            SectionCaption(title: title)
            VStack(spacing: 0, content: content)
                .glassSurface(cornerRadius: AppRadius.card)
        }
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

#Preview {
    ProfileView()
        .environment(SessionManager())
        .environment(AppearanceManager())
}
