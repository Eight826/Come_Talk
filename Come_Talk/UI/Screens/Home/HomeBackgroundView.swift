//
//  HomeBackgroundView.swift
//  Come_Talk
//
//  前端元件：滿版背景漸層 + 環境光暈 + 星空（黑夜）。
//

import SwiftUI

/// 首頁背景層 — 依天氣與時段呈現平滑漸層
struct HomeBackgroundView: View {
    let environment: HomeEnvironment
    /// 未孵化時使用夢幻漸層；孵化後使用環境漸層
    var useDreamyStyle: Bool

    var body: some View {
        ZStack {
            // 主漸層背景
            Group {
                if useDreamyStyle {
                    environment.dreamyGradient
                } else {
                    environment.backgroundGradient
                }
            }
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 1.2), value: environment.weather)
            .animation(.easeInOut(duration: 1.2), value: environment.timeOfDay)

            // 環境光暈球（參考網頁 ambient orbs）
            ambientOrbs

            // 黑夜星空點綴
            if environment.timeOfDay == .night && !useDreamyStyle {
                StarFieldView()
                    .ignoresSafeArea()
            }
        }
    }

    // MARK: - 光暈裝飾

    private var ambientOrbs: some View {
        let colors = environment.ambientOrbColors
        return ZStack {
            Circle()
                .fill(colors.primary)
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: -80, y: -120)

            Circle()
                .fill(colors.secondary)
                .frame(width: 220, height: 220)
                .blur(radius: 70)
                .offset(x: 100, y: 160)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 星空

/// 簡易星空粒子（黑夜模式）
private struct StarFieldView: View {
    private let starCount = 40

    var body: some View {
        Canvas { context, size in
            for index in 0..<starCount {
                // 以 index 產生穩定偽隨機位置
                let x = CGFloat((index * 73) % Int(size.width))
                let y = CGFloat((index * 47) % Int(size.height))
                let radius = CGFloat((index % 3) + 1) * 0.8
                let opacity = Double((index % 5) + 3) / 8.0

                let rect = CGRect(x: x, y: y, width: radius, height: radius)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(.white.opacity(opacity))
                )
            }
        }
        .opacity(0.7)
    }
}

#Preview {
    HomeBackgroundView(
        environment: HomeEnvironment(weather: .sunny, timeOfDay: .day),
        useDreamyStyle: false
    )
}
