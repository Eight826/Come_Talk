//
//  HomeBottomBarView.swift
//  Come_Talk
//
//  前端元件：底部浮動導覽與聊天按鈕（參考網頁版 Bottom Navigation）。
//

import SwiftUI

/// 底部 UI 叢集 — 玻璃質感導覽列與分頁切換
struct HomeBottomBarView: View {
    @Binding var selectedTab: AppTab
    var onChatTapped: () -> Void = {}

    var body: some View {
        VStack(spacing: 28) {
            if selectedTab == .home {
                chatButton
            }

            HStack(spacing: 8) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    navItem(tab: tab, isActive: selectedTab == tab)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .shadow(color: Color(hex: 0xD8B4FE).opacity(0.2), radius: 20)
            }
        }
    }

    private var chatButton: some View {
        Button {
            onChatTapped()
        } label: {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 56, height: 56)
                    .overlay {
                        Circle()
                            .stroke(.white.opacity(0.25), lineWidth: 1)
                    }
                    .shadow(color: AppTheme.primary.opacity(0.12), radius: 20)

                Image(systemName: "bubble.left.and.bubble.right")
                    .font(.title3)
                    .foregroundStyle(AppTheme.primaryDim.opacity(0.75))
            }
        }
        .buttonStyle(.plain)
    }

    private func navItem(tab: AppTab, isActive: Bool) -> some View {
        Button {
            selectedTab = tab
        } label: {
            Image(systemName: tab.icon)
                .font(.body.weight(isActive ? .semibold : .regular))
                .foregroundStyle(
                    isActive
                        ? Color(hex: 0xC4B5FD)
                        : Color(hex: 0xA78BFA).opacity(0.5)
                )
                .frame(width: 44, height: 44)
                .background {
                    if isActive {
                        Circle()
                            .fill(.white.opacity(0.45))
                            .scaleEffect(1.1)
                    }
                }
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
            HomeBottomBarView(selectedTab: $tab)
                .padding(.bottom, 32)
        }
    }
}
