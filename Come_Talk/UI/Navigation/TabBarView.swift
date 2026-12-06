import SwiftUI

struct TabBarView: View {
    @Binding var selectedTab: AppTab
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                if tab == .chat {
                    chatButton
                        .tutorialTarget(.chatOrb)
                } else {
                    item(tab)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 66)
        .background(IslandStyle.paper.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Divider() }
        .sensoryFeedback(.selection, trigger: selectedTab)
    }

    private var chatButton: some View {
        Button {
            selectedTab = .chat
        } label: {
            HStack(spacing: 5) {
                Image("IslandChat")
                    .resizable().scaledToFit()
                    .frame(width: 23, height: 23)
                Text("聊天").font(.subheadline.bold())
            }
            .foregroundStyle(.white)
            .frame(minWidth: 84, minHeight: 44)
            .background {
                RoundedRectangle(cornerRadius: 14)
                    .fill(IslandStyle.button)
                    .shadow(color: Color(hex: 0x422C7E), radius: 0, y: 3)
            }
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
            .foregroundStyle(isActive ? IslandStyle.violet : IslandStyle.muted)
            .frame(maxWidth: .infinity, minHeight: 66)
            .overlay(alignment: .top) {
                if isActive {
                    Capsule()
                        .fill(IslandStyle.violet)
                        .frame(width: 29, height: 3)
                        .matchedGeometryEffect(id: "pill", in: pill)
                }
            }
            .contentShape(Rectangle())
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
