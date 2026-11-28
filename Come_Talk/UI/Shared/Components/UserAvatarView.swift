//
//  UserAvatarView.swift
//  Come_Talk
//

import SDWebImageSwiftUI
import SwiftUI

struct UserAvatarView: View {
    let photoURL: String?
    var size: CGFloat = 40
    /// 個人頁大頭像可開啟品牌裝飾框（小樹葉）
    var showsBrandFrame: Bool = false

    private var hasPhoto: Bool {
        if let photoURL, URL(string: photoURL) != nil { return true }
        return false
    }

    var body: some View {
        ZStack {
            avatarContent
                .frame(width: size, height: size)
                .clipShape(Circle())

            Circle()
                .strokeBorder(
                    AngularGradient(
                        colors: hasPhoto
                            ? [
                                Color(hex: 0xF472B6),
                                Color(hex: 0xFB923C),
                                Color(hex: 0xC4B0E8),
                                Color(hex: 0xF472B6)
                            ]
                            : [
                                Color(hex: 0xF8E8F0),
                                Color(hex: 0xFFE8D6),
                                Color(hex: 0xE8DCF8),
                                Color(hex: 0xF8E8F0)
                            ],
                        center: .center
                    ),
                    lineWidth: showsBrandFrame ? 3.5 : 2
                )
                .frame(width: size + (showsBrandFrame ? 8 : 4), height: size + (showsBrandFrame ? 8 : 4))

            if showsBrandFrame {
                brandLeafBadge
            }
        }
        .frame(width: size + (showsBrandFrame ? 16 : 6), height: size + (showsBrandFrame ? 16 : 6))
    }

    @ViewBuilder
    private var avatarContent: some View {
        if let photoURL, let url = URL(string: photoURL) {
            WebImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                CompanionAvatarView(size: size)
            }
            .indicator(.activity)
            .transition(.fade(duration: 0.2))
        } else {
            CompanionAvatarView(size: size)
        }
    }

    private var brandLeafBadge: some View {
        Image(systemName: "leaf.fill")
            .font(.system(size: size * 0.16, weight: .semibold))
            .foregroundStyle(Color(hex: 0x6B9E5E))
            .padding(size * 0.06)
            .background {
                Circle()
                    .fill(Color.white.opacity(0.92))
                    .shadow(color: AppTheme.primary.opacity(0.1), radius: 4, y: 2)
            }
            .offset(x: size * 0.38, y: size * 0.36)
            .accessibilityHidden(true)
    }
}

#Preview("預設") {
    UserAvatarView(photoURL: nil, size: 88, showsBrandFrame: true)
        .padding()
}

#Preview("小尺寸") {
    UserAvatarView(photoURL: nil, size: 32)
        .padding()
}
