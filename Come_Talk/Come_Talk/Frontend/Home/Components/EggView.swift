//
//  EggView.swift
//  Come_Talk
//
//  前端元件：未孵化狀態的球體蛋 — 呼吸燈 + 上下浮動動畫。
//  視覺參考網頁版 iridescent-sphere。
//

import SwiftUI

/// 球體蛋 — 帶虹彩玻璃質感與生命感動畫
struct EggView: View {
    /// 吉祥物名稱（預設 Aria，對應網頁版）
    var name: String = "Aria"

    @State private var isFloatingUp = false
    @State private var breatheScale: CGFloat = 1.0
    @State private var glowOpacity: Double = 0.25

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                // 外層呼吸光暈
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                AppTheme.primaryFixedDim.opacity(glowOpacity),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 80,
                            endRadius: 160
                        )
                    )
                    .frame(width: 280, height: 280)
                    .scaleEffect(breatheScale * 1.05)

                // 虹彩球體本體
                Circle()
                    .fill(iridescentGradient)
                    .frame(width: 220, height: 220)
                    .overlay {
                        Circle()
                            .stroke(.white.opacity(0.4), lineWidth: 1)
                    }
                    .background {
                        Circle()
                            .fill(.ultraThinMaterial)
                    }
                    .shadow(color: Color(hex: 0xD8B4FE).opacity(0.35), radius: 30, y: 10)
                    .shadow(color: .white.opacity(0.5), radius: 8, x: -8, y: -8)
                    .scaleEffect(breatheScale)

                // 刻印名稱
                Text(name)
                    .font(.subheadline.weight(.medium))
                    .tracking(3)
                    .foregroundStyle(AppTheme.primary.opacity(0.45))
            }
            .offset(y: isFloatingUp ? -20 : 4)

            // 地面投影（深度感）
            Ellipse()
                .fill(Color.black.opacity(0.06))
                .frame(width: 100, height: 12)
                .blur(radius: 6)
                .offset(y: -8)
        }
        .onAppear { startAnimations() }
    }

    // MARK: - 虹彩漸層

    private var iridescentGradient: RadialGradient {
        RadialGradient(
            colors: [
                Color.white.opacity(0.85),
                AppTheme.primaryFixedDim.opacity(0.45),
                AppTheme.tertiaryContainer.opacity(0.35),
                Color(hex: 0x9FC6FF).opacity(0.25)
            ],
            center: UnitPoint(x: 0.3, y: 0.3),
            startRadius: 0,
            endRadius: 140
        )
    }

    // MARK: - 動畫

    private func startAnimations() {
        // 上下浮動（6 秒週期，對應網頁 animate-float）
        withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
            isFloatingUp = true
        }
        // 呼吸縮放
        withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
            breatheScale = 1.04
        }
        // 光暈呼吸
        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
            glowOpacity = 0.45
        }
    }
}

#Preview {
    ZStack {
        AppTheme.surface.ignoresSafeArea()
        EggView()
    }
}
