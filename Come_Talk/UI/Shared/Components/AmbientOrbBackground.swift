//
//  AmbientOrbBackground.swift
//  Come_Talk
//
//  共用的療癒背景：柔和漸層底色 + 緩慢漂移的漸層光球。
//  光球用 RadialGradient 畫出柔邊，不使用 .blur，GPU 負擔低。
//  系統開啟「減少動態」、低耗電模式、App 進入背景或 isActive = false 時停止漂移。
//

import SwiftUI

struct AmbientOrbBackground: View {
    enum Palette: Equatable {
        /// 淺色日間：E4F0FA → E8DCF8 → FFE6CC
        case standard
        /// 未孵化的夢幻粉：F8E8F0 → FFE8D6 → EDE4F8
        case dreamy
        /// 夜晚：0E1218 → 221848 → 1A3A58
        case night
        /// 依淺／深色自動選 standard 或 night
        case automatic
    }

    var palette: Palette = .automatic
    /// 看不到這個畫面時（例如切到別的分頁）設為 false，停止動畫
    var isActive: Bool = true

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var drifting = false

    private var resolved: Palette {
        guard palette == .automatic else { return palette }
        return colorScheme == .dark ? .night : .standard
    }

    private var shouldAnimate: Bool {
        isActive && !reduceMotion && !isLowPower && scenePhase == .active
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: Self.baseColors(for: resolved),
                    startPoint: UnitPoint(x: 0.1, y: 0),
                    endPoint: UnitPoint(x: 0.9, y: 1)
                )

                ForEach(Array(Self.orbs(for: resolved).enumerated()), id: \.offset) { _, orb in
                    OrbShape(orb: orb, canvas: proxy.size, drifting: drifting)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .animation(.easeInOut(duration: 1.2), value: resolved)
        .onAppear { drifting = shouldAnimate }
        .onChange(of: shouldAnimate) { _, newValue in drifting = newValue }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSProcessInfoPowerStateDidChange) {
                isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
        }
    }

    // MARK: - 色票

    static func baseColors(for palette: Palette) -> [Color] {
        switch palette {
        case .standard, .automatic:
            [Color(hex: 0xE4F0FA), Color(hex: 0xE8DCF8), Color(hex: 0xFFE6CC)]
        case .dreamy:
            [Color(hex: 0xF8E8F0), Color(hex: 0xFFE8D6), Color(hex: 0xEDE4F8)]
        case .night:
            [Color(hex: 0x0E1218), Color(hex: 0x221848), Color(hex: 0x1A3A58)]
        }
    }

    static func orbs(for palette: Palette) -> [Orb] {
        switch palette {
        case .standard, .automatic:
            [
                Orb(color: Color(hex: 0xC4B0E8), alpha: 0.8, diameter: 0.9, anchor: .init(x: 0.05, y: 0.12),
                    travel: .init(width: 0.2, height: 0.16), scale: 1.12, duration: 22),
                Orb(color: Color(hex: 0xFFD4B8), alpha: 0.85, diameter: 0.85, anchor: .init(x: 0.98, y: 0.5),
                    travel: .init(width: -0.22, height: -0.08), scale: 0.9, duration: 26),
                Orb(color: Color(hex: 0xB7D3FF), alpha: 0.75, diameter: 0.6, anchor: .init(x: 0.18, y: 0.86),
                    travel: .init(width: 0.28, height: -0.1), scale: 1.15, duration: 18),
                Orb(color: Color(hex: 0xE666AA), alpha: 0.18, diameter: 0.55, anchor: .init(x: 0.85, y: 0.08),
                    travel: .init(width: -0.18, height: 0.12), scale: 1.08, duration: 30)
            ]
        case .dreamy:
            [
                Orb(color: Color(hex: 0xF673B7), alpha: 0.28, diameter: 0.9, anchor: .init(x: 0.08, y: 0.15),
                    travel: .init(width: 0.2, height: 0.14), scale: 1.1, duration: 22),
                Orb(color: Color(hex: 0xFFD4B8), alpha: 0.85, diameter: 0.85, anchor: .init(x: 0.96, y: 0.48),
                    travel: .init(width: -0.2, height: -0.1), scale: 0.92, duration: 26),
                Orb(color: Color(hex: 0xC4B0E8), alpha: 0.7, diameter: 0.65, anchor: .init(x: 0.2, y: 0.85),
                    travel: .init(width: 0.25, height: -0.1), scale: 1.12, duration: 20)
            ]
        case .night:
            [
                Orb(color: Color(hex: 0x6A52A8), alpha: 0.55, diameter: 0.92, anchor: .init(x: 0.05, y: 0.12),
                    travel: .init(width: 0.18, height: 0.16), scale: 1.12, duration: 24),
                Orb(color: Color(hex: 0x3D6898), alpha: 0.55, diameter: 0.88, anchor: .init(x: 0.98, y: 0.52),
                    travel: .init(width: -0.2, height: -0.08), scale: 0.9, duration: 28),
                Orb(color: Color(hex: 0xE666AA), alpha: 0.22, diameter: 0.66, anchor: .init(x: 0.22, y: 0.85),
                    travel: .init(width: 0.3, height: -0.06), scale: 1.15, duration: 32)
            ]
        }
    }
}

// MARK: - 光球

extension AmbientOrbBackground {
    struct Orb {
        let color: Color
        let alpha: Double
        /// 直徑，相對畫面寬度
        let diameter: CGFloat
        /// 中心點，相對畫面尺寸
        let anchor: UnitPoint
        /// 漂移距離，相對畫面寬度
        let travel: CGSize
        let scale: CGFloat
        /// 單程秒數
        let duration: Double
    }
}

private struct OrbShape: View {
    let orb: AmbientOrbBackground.Orb
    let canvas: CGSize
    let drifting: Bool

    var body: some View {
        let size = canvas.width * orb.diameter
        Circle()
            .fill(
                RadialGradient(
                    colors: [orb.color.opacity(orb.alpha), orb.color.opacity(orb.alpha * 0.45), orb.color.opacity(0)],
                    center: .center,
                    startRadius: 0,
                    endRadius: size * 0.5
                )
            )
            .frame(width: size, height: size)
            .scaleEffect(drifting ? orb.scale : 1)
            .offset(
                x: drifting ? orb.travel.width * canvas.width : 0,
                y: drifting ? orb.travel.height * canvas.width : 0
            )
            .position(x: orb.anchor.x * canvas.width, y: orb.anchor.y * canvas.height)
            .animation(
                drifting
                    ? .easeInOut(duration: orb.duration).repeatForever(autoreverses: true)
                    : .easeOut(duration: 1.5),
                value: drifting
            )
    }
}

#Preview("日間") {
    AmbientOrbBackground(palette: .standard)
}

#Preview("夜晚") {
    AmbientOrbBackground(palette: .night)
}
