//
//  BreathingOrb.swift
//  Come_Talk
//
//  呼吸光球：吸 4 秒、吐 4 秒的緩慢縮放，用於啟動與載入畫面。
//

import SwiftUI

struct BreathingOrb<Content: View>: View {
    var diameter: CGFloat = 160
    @ViewBuilder var content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var inhale = false

    var body: some View {
        ZStack {
            // 外圈柔光
            Circle()
                .fill(
                    RadialGradient(
                        colors: [AppTheme.primaryFixedDim.opacity(0.35), AppTheme.tertiaryContainer.opacity(0.18), .clear],
                        center: .center,
                        startRadius: diameter * 0.2,
                        endRadius: diameter * 0.95
                    )
                )
                .frame(width: diameter * 1.9, height: diameter * 1.9)
                .scaleEffect(inhale ? 1.08 : 0.9)

            // 本體
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, Color(hex: 0xF8E8F0), AppTheme.tertiaryContainer.opacity(0.9)],
                        center: UnitPoint(x: 0.35, y: 0.3),
                        startRadius: 0,
                        endRadius: diameter * 0.7
                    )
                )
                .overlay(Circle().strokeBorder(.white.opacity(0.8), lineWidth: 1))
                .shadow(color: AppTheme.tertiary.opacity(0.2), radius: 24, y: 14)
                .frame(width: diameter, height: diameter)
                .scaleEffect(inhale ? 1.06 : 0.94)

            content()
        }
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(AppMotion.breath) { inhale = true }
        }
    }
}

extension BreathingOrb where Content == EmptyView {
    init(diameter: CGFloat = 160) {
        self.diameter = diameter
        self.content = { EmptyView() }
    }
}

/// 三顆依序淡入淡出的載入點
struct LoadingDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.4)) { context in
            let tick = Int(context.date.timeIntervalSinceReferenceDate / 0.4) % 3
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(AppTheme.primary)
                        .frame(width: 7, height: 7)
                        .opacity(reduceMotion ? 0.6 : (index == tick ? 0.9 : 0.25))
                        .animation(.easeInOut(duration: 0.35), value: tick)
                }
            }
        }
        .accessibilityLabel("載入中")
    }
}

/// 蛋形（上窄下寬）
struct EggShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: w * 0.5, y: 0))
        path.addCurve(to: CGPoint(x: w, y: h * 0.62),
                      control1: CGPoint(x: w * 0.82, y: 0),
                      control2: CGPoint(x: w, y: h * 0.34))
        path.addCurve(to: CGPoint(x: w * 0.5, y: h),
                      control1: CGPoint(x: w, y: h * 0.86),
                      control2: CGPoint(x: w * 0.78, y: h))
        path.addCurve(to: CGPoint(x: 0, y: h * 0.62),
                      control1: CGPoint(x: w * 0.22, y: h),
                      control2: CGPoint(x: 0, y: h * 0.86))
        path.addCurve(to: CGPoint(x: w * 0.5, y: 0),
                      control1: CGPoint(x: 0, y: h * 0.34),
                      control2: CGPoint(x: w * 0.18, y: 0))
        path.closeSubpath()
        return path
    }
}
