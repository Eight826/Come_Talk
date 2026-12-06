import SwiftUI

enum IslandStyle {
    static let paper = Color(light: 0xFFFDFD, dark: 0x24213A)
    static let ink = Color(light: 0x302945, dark: 0xF9F4FF)
    static let muted = Color(light: 0x655F78, dark: 0xC3BDD7)
    static let violet = Color(light: 0x6542B8, dark: 0xC6ACFF)
    static let lilac = Color(light: 0xEEE9FA, dark: 0x494261)
    static let button = Color(hex: 0x6846B9)
    static let canvas = Color(light: 0xF8F6FD, dark: 0x18162A)
}

extension View {
    func islandCard(radius: CGFloat = 18) -> some View {
        background {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(IslandStyle.paper)
                .overlay {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(IslandStyle.violet.opacity(0.14), lineWidth: 1)
                }
                .shadow(color: Color.black.opacity(0.06), radius: 5, y: 3)
        }
    }
}

extension MascotMood {
    var ariaArtwork: String {
        switch self {
        case .normal: return "AriaNormal"
        case .happy: return "AriaHappy"
        case .sad: return "AriaSad"
        case .angry: return "AriaAngry"
        }
    }
}
