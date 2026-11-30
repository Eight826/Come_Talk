//
//  ChatHelpResourcesSheet.swift
//  Come_Talk
//
//  求助資源 — 列出 help_resources，可直接撥號。聊天室與個人頁共用。
//

import SwiftUI

struct ChatHelpResourcesSheet: View {
    var onClose: () -> Void

    @State private var viewModel = HelpResourcesViewModel()

    /// 最醒目的撥號按鈕：優先 1925 安心專線，否則第一個全國資源
    private var primaryResource: HelpResource? {
        viewModel.nationalResources.first { $0.phone == "1925" && $0.telURL != nil }
            ?? viewModel.nationalResources.first { $0.telURL != nil }
    }

    private var otherNational: [HelpResource] {
        viewModel.nationalResources.filter { $0.id != primaryResource?.id }
    }

    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.l) {
                    header

                    if let primary = primaryResource, let url = primary.telURL {
                        Link(destination: url) {
                            Label("撥打 \(primary.phone) \(primary.name)", systemImage: "phone.fill")
                                .font(AppFont.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .background(Capsule().fill(AppTheme.primary))
                                .shadow(color: AppTheme.primary.opacity(0.25), radius: 10, y: 8)
                        }
                        .buttonStyle(PressableButtonStyle())
                    }

                    resourceGroup(title: "全國資源", items: otherNational)
                    resourceGroup(title: "校內資源", items: viewModel.campusResources)

                    if viewModel.isFallback {
                        Text("目前顯示內建清單（暫時無法取得最新資料）。")
                            .font(AppFont.footnote)
                            .foregroundStyle(AppTheme.secondaryLabel)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, AppSpacing.page)
                .padding(.top, AppSpacing.xl)
                .padding(.bottom, AppSpacing.xxl)
            }
            .scrollIndicators(.hidden)
            .overlay {
                if viewModel.isLoading && viewModel.resources.isEmpty {
                    ProgressView().tint(AppTheme.primary)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(AppRadius.sheet)
        .task { await viewModel.load() }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: AppSpacing.m) {
            VStack(alignment: .leading, spacing: 6) {
                Text("你不需要一個人撐著")
                    .font(AppFont.title2)
                    .foregroundStyle(AppTheme.label)
                    .accessibilityAddTraits(.isHeader)
                Text("如果你現在感到不安全或非常痛苦，請立即聯絡以下資源，或撥打 119／110。")
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            CircleIconButton(systemImage: "xmark", accessibilityLabel: "關閉", tint: AppTheme.secondaryLabel, action: onClose)
        }
    }

    @ViewBuilder
    private func resourceGroup(title: String, items: [HelpResource]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.s) {
                SectionCaption(title: title)
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, resource in
                        if index > 0 {
                            Rectangle().fill(AppTheme.separator).frame(height: 1).padding(.leading, AppSpacing.l)
                        }
                        resourceRow(resource)
                    }
                }
                .glassSurface(cornerRadius: AppRadius.card)
            }
        }
    }

    private func resourceRow(_ resource: HelpResource) -> some View {
        HStack(spacing: AppSpacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(resource.name)
                    .font(AppFont.body)
                    .foregroundStyle(AppTheme.label)
                Text([resource.phone, resource.hours].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(AppFont.footnote)
                    .foregroundStyle(AppTheme.secondaryLabel)
            }
            Spacer(minLength: 0)
            if let url = resource.telURL {
                Link(destination: url) {
                    Image(systemName: "phone.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(AppTheme.secondary)
                        .frame(width: AppSpacing.minTouch, height: AppSpacing.minTouch)
                        .background(Circle().fill(AppTheme.secondary.opacity(0.1)))
                }
                .accessibilityLabel("撥打 \(resource.name) \(resource.phone)")
            }
        }
        .padding(.leading, AppSpacing.l)
        .padding(.trailing, AppSpacing.m)
        .frame(minHeight: 64)
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        ChatHelpResourcesSheet(onClose: {})
    }
}
