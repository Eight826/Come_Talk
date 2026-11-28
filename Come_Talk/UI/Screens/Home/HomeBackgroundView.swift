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

            ambientOrbs
            floatingDecor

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

    /// 低對比浮空裝飾 — 淡雲朵與粒子光點
    private var floatingDecor: some View {
        ZStack {
            SoftCloudBlob(width: 120, height: 44, opacity: 0.22)
                .offset(x: -90, y: 40)
            SoftCloudBlob(width: 96, height: 36, opacity: 0.18)
                .offset(x: 110, y: -30)
            SoftCloudBlob(width: 140, height: 50, opacity: 0.14)
                .offset(x: 20, y: 120)

            FloatingSparkleField(particleCount: 28)
                .opacity(0.55)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 淡雲朵

private struct SoftCloudBlob: View {
    let width: CGFloat
    let height: CGFloat
    let opacity: Double

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(opacity))
                .frame(width: height * 0.9, height: height * 0.9)
                .offset(x: -width * 0.22)
            Circle()
                .fill(Color.white.opacity(opacity * 0.9))
                .frame(width: height, height: height)
            Circle()
                .fill(Color.white.opacity(opacity * 0.85))
                .frame(width: height * 0.85, height: height * 0.85)
                .offset(x: width * 0.22)
        }
        .frame(width: width, height: height)
        .blur(radius: 6)
    }
}

// MARK: - 粒子光點

private struct FloatingSparkleField: View {
    let particleCount: Int

    var body: some View {
        Canvas { context, size in
            for index in 0..<particleCount {
                let x = CGFloat((index * 61 + 13) % max(Int(size.width), 1))
                let y = CGFloat((index * 43 + 29) % max(Int(size.height), 1))
                let radius = CGFloat((index % 3) + 1) * 0.65
                let alpha = Double((index % 4) + 2) / 10.0

                let rect = CGRect(x: x, y: y, width: radius, height: radius)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(Color(hex: 0xFFE8CC).opacity(alpha))
                )
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - 星空

/// 簡易星空粒子（黑夜模式）
private struct StarFieldView: View {
    private let starCount = 40

    var body: some View {
        Canvas { context, size in
            for index in 0..<starCount {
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
