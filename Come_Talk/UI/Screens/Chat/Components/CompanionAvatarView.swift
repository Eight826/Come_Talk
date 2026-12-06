import SwiftUI

struct CompanionAvatarView: View {
    var size: CGFloat = 40

    var body: some View {
        Image("AriaNormal")
            .resizable().scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 16) {
        CompanionAvatarView(size: 40)
        CompanionAvatarView(size: 32)
    }
    .padding()
    .background(AppTheme.surface)
}
