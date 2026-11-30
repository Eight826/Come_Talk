//
//  ComeTalkBrandTitle.swift
//  Come_Talk
//
//  品牌標題：單層漸層字（主色 → 陪伴者紫 → 藍），不使用逐格動畫。
//

import SwiftUI

struct ComeTalkBrandTitle: View {
    var size: CGFloat = 40

    var body: some View {
        Text("Come Talk")
            .font(.system(size: size, weight: .bold, design: .rounded))
            .foregroundStyle(AppTheme.brandGradient)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    ZStack {
        AmbientOrbBackground()
        ComeTalkBrandTitle()
    }
}
