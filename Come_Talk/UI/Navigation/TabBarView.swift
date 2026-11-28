//
//  TabBarView.swift
//  Come_Talk
//
//  底部浮動導覽列。
//

import SwiftUI

/// 底部 UI 叢集 — 玻璃質感導覽列與分頁切換
struct TabBarView: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                navItem(tab: tab, isActive: selectedTab == tab)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay {
                    Capsule()
                        .stroke(Color.white.opacity(0.35), lineWidth: 1)
                }
                .shadow(color: Color(hex: 0xD8B4FE).opacity(0.22), radius: 16, y: 6)
        }
        .padding(.horizontal, 28)
    }

    private func navItem(tab: AppTab, isActive: Bool) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 2) {
                Image(systemName: tab.icon)
                    .font(.system(size: 13, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(
                        isActive
                            ? Color(hex: 0xC4B5FD)
                            : Color(hex: 0xA78BFA).opacity(0.55)
                    )
                    .frame(width: 34, height: 26)
                    .background {
                        if isActive {
                            Capsule()
                                .fill(.white.opacity(0.5))
                                .frame(width: 36, height: 24)
                        }
                    }

                Text(tab.title)
                    .font(.system(size: 9, weight: isActive ? .semibold : .medium))
                    .foregroundStyle(
                        isActive
                            ? AppTheme.onSurface.opacity(0.75)
                            : AppTheme.onSurfaceVariant.opacity(0.45)
                    )
            }
            .frame(minHeight: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
    }
}

#Preview {
    @Previewable @State var tab: AppTab = .home

    ZStack {
        Color.purple.opacity(0.1).ignoresSafeArea()
        VStack {
            Spacer()
            TabBarView(selectedTab: $tab)
                .padding(.bottom, 24)
        }
    }
}
