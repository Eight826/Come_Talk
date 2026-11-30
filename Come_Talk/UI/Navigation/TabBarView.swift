//
//  TabBarView.swift
//  Come_Talk
//
//  底部浮動玻璃導覽列（高 64pt，選中的分頁有主色膠囊）。
//

import SwiftUI

struct TabBarView: View {
    @Binding var selectedTab: AppTab
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                if tab == .chat {
                    Color.clear.frame(width: 76)
                } else {
                    item(tab)
                }
            }
        }
        .padding(.horizontal, 6)
        .frame(height: 64)
        .glassSurface(cornerRadius: 32)
        .overlay(alignment: .top) {
            chatOrb
                .tutorialTarget(.chatOrb)
                .offset(y: -22)
        }
        .sensoryFeedback(.selection, trigger: selectedTab)
        // 預留光球凸出的高度，內容才不會被擋住
        .padding(.top, 24)
        .padding(.horizontal, AppSpacing.page)
        .padding(.bottom, 4)
    }

    /// 中間凸起的光球：隨時一鍵進入聊天
    private var chatOrb: some View {
        Button {
            selectedTab = .chat
        } label: {
            Image(systemName: "ellipsis.bubble.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [AppTheme.primaryContainer, AppTheme.primary, AppTheme.tertiary],
                                center: UnitPoint(x: 0.35, y: 0.28),
                                startRadius: 0,
                                endRadius: 46
                            )
                        )
                        .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: 3))
                        .shadow(color: AppTheme.primary.opacity(0.35), radius: 13, y: 12)
                }
                .contentShape(Circle())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.92))
        .accessibilityLabel("和 \(AppTheme.assistantName) 聊天")
    }

    private func item(_ tab: AppTab) -> some View {
        let isActive = selectedTab == tab
        return Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 2) {
                Image(systemName: isActive ? tab.selectedIcon : tab.icon)
                    .font(.system(size: 19, weight: isActive ? .semibold : .regular))
                    .frame(height: 24)
                Text(tab.title)
                    .font(.system(size: 10, weight: isActive ? .semibold : .medium))
            }
            .foregroundStyle(isActive ? AppTheme.accent : AppTheme.secondaryLabel)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background {
                if isActive {
                    Capsule()
                        .fill(AppTheme.primary.opacity(0.12))
                        .matchedGeometryEffect(id: "pill", in: pill)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle(scale: 0.94))
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var tab: AppTab = .home

    ZStack {
        AmbientOrbBackground()
        VStack {
            Spacer()
            TabBarView(selectedTab: $tab)
        }
    }
}
