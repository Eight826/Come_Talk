//
//  EmotionIslandView.swift
//  Come_Talk
//
//  前端元件：情緒動態島核心區域 — 整合蛋、吉祥物。
//  未來此 ZStack 可嵌入 Unity3D 視圖。
//

import SwiftUI

/// 情緒動態島 — 首頁中央主視覺
struct EmotionIslandView: View {
    let isHatched: Bool
    let mascotMood: MascotMood

    var body: some View {
        ZStack {
            if isHatched {
                hatchedContent
                    .transition(.scale.combined(with: .opacity))
            } else {
                unhatchedContent
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.75), value: isHatched)
    }

    // MARK: - 未孵化：球體蛋

    private var unhatchedContent: some View {
        EggView(name: "Aria")
    }

    // MARK: - 已孵化：吉祥物

    private var hatchedContent: some View {
        ZStack {
            // 孵化後的柔和底座（取代土地）
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: 0xC4A882).opacity(0.5),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 50)
                .offset(y: 68)

            MascotView(mascotMood: mascotMood, name: "Aria")
                .offset(y: -8)
        }
    }
}

#Preview("未孵化") {
    EmotionIslandView(isHatched: false, mascotMood: .normal)
        .frame(height: 400)
        .background(Color.pink.opacity(0.1))
}

#Preview("已孵化") {
    EmotionIslandView(isHatched: true, mascotMood: .sad)
        .frame(height: 400)
        .background(Color.blue.opacity(0.1))
}
