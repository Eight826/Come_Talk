//
//  SplashView.swift
//  Come_Talk
//
//  啟動畫面：呼吸光球裡的蛋 + 品牌字。App 一開啟到確認登入狀態前顯示。
//

import SwiftUI

struct SplashView: View {
    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)

            VStack(spacing: AppSpacing.xxl) {
                Spacer()

                BreathingOrb(diameter: 150) {
                    EggShape()
                        .fill(
                            LinearGradient(
                                colors: [.white, Color(hex: 0xFFE8D6), AppTheme.primaryContainer.opacity(0.55)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(EggShape().stroke(.white.opacity(0.9), lineWidth: 1))
                        .frame(width: 58, height: 72)
                        .shadow(color: AppTheme.primary.opacity(0.15), radius: 8, y: 6)
                }

                VStack(spacing: AppSpacing.s) {
                    ComeTalkBrandTitle(size: 40)
                    Text("慢慢說，我在這裡")
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                }

                Spacer()

                LoadingDots()
                    .padding(.bottom, 56)
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Come Talk，載入中")
    }
}

#Preview {
    SplashView()
}
