//
//  ComeTalkBrandTitle.swift
//  Come_Talk
//
//  登入／品牌標題 — 圓潤雲朵感；底色常在，海浪高光整段掃過。
//

import SwiftUI

struct ComeTalkBrandTitle: View {
    var size: CGFloat = 42

    /// 固定底色：顏色始終都在字上
    private let baseColors: [Color] = [
        Color.white.opacity(0.95),
        Color.pink.opacity(0.78),
        Color.purple.opacity(0.62),
        Color.cyan.opacity(0.7),
        Color.mint.opacity(0.58),
        Color.pink.opacity(0.7),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { context in
            let phase = wavePhase(at: context.date)

            ZStack {
                cloudGlow(phase: phase)

                titleText
                    .foregroundStyle(baseGradient)
                    .shadow(color: Color.white.opacity(0.85), radius: 0, x: 0, y: 1)
                    .shadow(color: Color.pink.opacity(0.28), radius: 10, y: 4)
                    .shadow(color: Color.cyan.opacity(0.2), radius: 16, y: 6)
                    .overlay {
                        // 一道浪：Come → Talk 整段掃過後再反彈
                        titleText
                            .foregroundStyle(waveHighlight(crest: phase))
                            .mask(titleText)
                            .blendMode(.softLight)
                            .allowsHitTesting(false)
                    }
                    .overlay {
                        // 同方向略落後的浪峰，不另外在中段反彈
                        titleText
                            .foregroundStyle(waveCrest(crest: max(phase - 0.06, 0)))
                            .mask(titleText)
                            .blendMode(.plusLighter)
                            .opacity(0.55)
                            .allowsHitTesting(false)
                    }
            }
        }
        .accessibilityAddTraits(.isHeader)
        .accessibilityLabel("Come Talk")
    }

    private var titleText: some View {
        Text("Come Talk")
            .font(.system(size: size, weight: .black, design: .rounded))
            .tracking(1.2)
    }

    private var baseGradient: LinearGradient {
        LinearGradient(
            colors: baseColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// 0 = Come 左側，1 = Talk 右側；到底後原路反彈。再放慢兩倍。
    private func wavePhase(at date: Date) -> CGFloat {
        let oneWay: TimeInterval = 12.8
        let period = oneWay * 2
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period)
        if t <= oneWay {
            return CGFloat(t / oneWay)
        }
        return CGFloat(1 - (t - oneWay) / oneWay)
    }

    private func waveHighlight(crest: CGFloat) -> LinearGradient {
        let undulation = 0.06 * sin(crest * CGFloat.pi)

        return LinearGradient(
            stops: [
                .init(color: .clear, location: clamped(crest - 0.28)),
                .init(color: Color.cyan.opacity(0.15), location: clamped(crest - 0.14)),
                .init(color: Color.white.opacity(0.55), location: clamped(crest - 0.03)),
                .init(color: Color.mint.opacity(0.35), location: clamped(crest + 0.02)),
                .init(color: Color.white.opacity(0.2), location: clamped(crest + 0.12)),
                .init(color: .clear, location: clamped(crest + 0.26)),
            ],
            startPoint: UnitPoint(x: 0, y: 0.35 + undulation),
            endPoint: UnitPoint(x: 1, y: 0.65 - undulation)
        )
    }

    private func waveCrest(crest: CGFloat) -> LinearGradient {
        let undulation = 0.08 * sin(crest * CGFloat.pi + 0.4)

        return LinearGradient(
            stops: [
                .init(color: .clear, location: clamped(crest - 0.1)),
                .init(color: Color.white.opacity(0.85), location: clamped(crest)),
                .init(color: Color.cyan.opacity(0.4), location: clamped(crest + 0.03)),
                .init(color: .clear, location: clamped(crest + 0.12)),
            ],
            startPoint: UnitPoint(x: 0, y: 0.4 + undulation),
            endPoint: UnitPoint(x: 1, y: 0.6 - undulation)
        )
    }

    private func clamped(_ value: CGFloat) -> CGFloat {
        min(max(value, 0), 1)
    }

    private func cloudGlow(phase: CGFloat) -> some View {
        let breathe = 0.5 + 0.1 * sin(phase * CGFloat.pi * 2)
        return HStack(spacing: -18) {
            Capsule()
                .fill(Color.white.opacity(breathe))
                .frame(width: size * 1.15, height: size * 0.55)
                .blur(radius: 10)
            Capsule()
                .fill(Color.pink.opacity(0.22 + 0.08 * sin(phase * CGFloat.pi * 2 + 1)))
                .frame(width: size * 0.9, height: size * 0.48)
                .blur(radius: 12)
            Capsule()
                .fill(Color.cyan.opacity(0.18 + 0.08 * sin(phase * CGFloat.pi * 2 + 2)))
                .frame(width: size * 0.85, height: size * 0.45)
                .blur(radius: 11)
        }
        .offset(y: size * 0.08)
        .allowsHitTesting(false)
    }
}

#Preview {
    ZStack {
        LinearGradient(
            colors: [Color.purple.opacity(0.15), Color.cyan.opacity(0.12)],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()

        ComeTalkBrandTitle()
    }
}
