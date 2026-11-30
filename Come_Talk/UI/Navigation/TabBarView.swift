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
                item(tab)
            }
        }
        .padding(.horizontal, 6)
        .frame(height: 64)
        .sensoryFeedback(.selection, trigger: selectedTab)
        .glassSurface(cornerRadius: 32)
        .padding(.horizontal, AppSpacing.page)
        .padding(.bottom, 4)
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
