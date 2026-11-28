//
//  ChatHelpResourcesSheet.swift
//  Come_Talk
//
//  聊天室「求助資源」Sheet — 列出 help_resources，可直接撥號。
//

import SwiftUI

struct ChatHelpResourcesSheet: View {
    var onClose: () -> Void

    @State private var viewModel = HelpResourcesViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("如果你現在感到不安全或非常痛苦，請立即聯絡以下資源，或撥打 119／110。")
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.onSurfaceVariant)
                }

                resourceSection(title: "校內資源", items: viewModel.campusResources)
                resourceSection(title: "全國資源", items: viewModel.nationalResources)

                if viewModel.isFallback {
                    Section {
                        Text("目前顯示內建清單（無法取得最新資料）。")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.8))
                    }
                }
            }
            .overlay {
                if viewModel.isLoading && viewModel.resources.isEmpty {
                    ProgressView().tint(AppTheme.primary)
                }
            }
            .navigationTitle("求助資源")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("關閉", action: onClose)
                }
            }
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private func resourceSection(title: String, items: [HelpResource]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { resource in
                    resourceRow(resource)
                }
            }
        }
    }

    private func resourceRow(_ resource: HelpResource) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(resource.name)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppTheme.onSurface)
                if !resource.hours.isEmpty {
                    Text(resource.hours)
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.onSurfaceVariant)
                }
            }
            Spacer()
            if let url = resource.telURL {
                Link(destination: url) {
                    Label(resource.phone, systemImage: "phone.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppTheme.primary)
                }
                .accessibilityLabel("撥打 \(resource.name) \(resource.phone)")
            } else {
                Text(resource.phone)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ChatHelpResourcesSheet(onClose: {})
}
