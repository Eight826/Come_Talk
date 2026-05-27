//
//  MascotView.swift
//  Come_Talk
//
//  前端元件：孵化後的情緒吉祥物（像素圖資源）。
//

import SwiftUI

/// 情緒吉祥物 — 依 mascotMood 顯示對應像素圖
struct MascotView: View {
    let mascotMood: MascotMood
    var name: String = "Aria"

    @State private var bounce = false

    var body: some View {
        VStack(spacing: 16) {
            Image(mascotMood.assetName)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(width: 160, height: 160)
                .scaleEffect(bounce ? 1.03 : 1.0)
                .shadow(color: .black.opacity(0.12), radius: 12, y: 8)

            Text(name)
                .font(.headline.weight(.semibold))
                .tracking(2)
                .foregroundStyle(AppTheme.primary.opacity(0.7))
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                bounce = true
            }
        }
    }
}

#Preview("待機") {
    MascotView(mascotMood: .normal)
}

#Preview("開心") {
    MascotView(mascotMood: .happy)
}
