//
//  UserAvatarView.swift
//  Come_Talk
//

import SDWebImageSwiftUI
import SwiftUI

struct UserAvatarView: View {
    let photoURL: String?
    var size: CGFloat = 40

    var body: some View {
        Group {
            if let photoURL, let url = URL(string: photoURL) {
                WebImage(url: url) { image in
                    image.resizable()
                } placeholder: {
                    placeholder
                }
                .indicator(.activity)
                .transition(.fade(duration: 0.2))
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            Circle()
                .stroke(AppTheme.primary.opacity(0.12), lineWidth: 1)
        }
    }

    private var placeholder: some View {
        Image(systemName: "person.circle.fill")
            .resizable()
            .scaledToFit()
            .foregroundStyle(AppTheme.onSurfaceVariant.opacity(0.35))
    }
}

#Preview {
    UserAvatarView(photoURL: nil, size: 48)
        .padding()
}
