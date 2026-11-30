//
//  TutorialOverlay.swift
//  Come_Talk
//
//  聚光燈導覽：畫面變暗、只亮出目前介紹的元件，下方（或上方）卡片說明用法。
//  元件用 .tutorialTarget(_:) 標記位置；找不到位置的步驟會自動略過。
//

import SwiftUI

// MARK: - 標記元件位置

struct TutorialAnchorKey: PreferenceKey {
    static let defaultValue: [TutorialTarget: Anchor<CGRect>] = [:]

    static func reduce(value: inout [TutorialTarget: Anchor<CGRect>], nextValue: () -> [TutorialTarget: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// 讓導覽可以聚焦在這個元件上
    func tutorialTarget(_ target: TutorialTarget) -> some View {
        anchorPreference(key: TutorialAnchorKey.self, value: .bounds) { [target: $0] }
    }
}

// MARK: - 聚光燈遮罩

/// 全螢幕暗色，挖空一個圓角矩形；位置可以動畫移動
private struct SpotlightShape: Shape {
    var hole: CGRect
    var cornerRadius: CGFloat

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<AnimatablePair<CGFloat, CGFloat>, CGFloat>> {
        get {
            AnimatablePair(
                AnimatablePair(hole.origin.x, hole.origin.y),
                AnimatablePair(AnimatablePair(hole.size.width, hole.size.height), cornerRadius)
            )
        }
        set {
            hole = CGRect(
                x: newValue.first.first,
                y: newValue.first.second,
                width: newValue.second.first.first,
                height: newValue.second.first.second
            )
            cornerRadius = newValue.second.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addRoundedRect(in: hole, cornerSize: CGSize(width: cornerRadius, height: cornerRadius), style: .continuous)
        return path
    }
}

// MARK: - 導覽層

struct TutorialOverlay: View {
    let steps: [TutorialStep]
    let anchors: [TutorialTarget: Anchor<CGRect>]
    @Binding var index: Int
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let padding: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            let available = steps.filter { anchors[$0.target] != nil }
            if available.isEmpty {
                Color.clear.onAppear(perform: onFinish)
            } else {
                let current = min(index, available.count - 1)
                let step = available[current]
                let target = proxy[anchors[step.target]!].insetBy(dx: -padding, dy: -padding)
                let showBelow = target.midY < proxy.size.height / 2

                ZStack(alignment: .top) {
                    SpotlightShape(hole: target, cornerRadius: step.cornerRadius + padding)
                        .fill(Color(hex: 0x16102C).opacity(0.58), style: FillStyle(eoFill: true))
                        .contentShape(Rectangle())
                        .onTapGesture {}

                    RoundedRectangle(cornerRadius: step.cornerRadius + padding, style: .continuous)
                        .strokeBorder(.white.opacity(0.9), lineWidth: 2)
                        .frame(width: target.width, height: target.height)
                        .position(x: target.midX, y: target.midY)
                        .allowsHitTesting(false)

                    VStack(spacing: 0) {
                        if showBelow {
                            Color.clear.frame(height: target.maxY + 14)
                            card(step: step, number: current, total: available.count)
                            Spacer(minLength: 0)
                        } else {
                            Spacer(minLength: 0)
                            card(step: step, number: current, total: available.count)
                            Color.clear.frame(height: max(proxy.size.height - target.minY + 14, 0))
                        }
                    }
                    .padding(.horizontal, AppSpacing.page)
                }
                .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.86), value: current)
            }
        }
        .ignoresSafeArea()
        .transition(.opacity)
    }

    private func card(step: TutorialStep, number: Int, total: Int) -> some View {
        let isLast = number == total - 1
        return VStack(alignment: .leading, spacing: AppSpacing.s) {
            HStack {
                Text("\(number + 1) / \(total)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.tertiary)
                Spacer()
                HStack(spacing: 5) {
                    ForEach(0..<total, id: \.self) { dot in
                        Capsule()
                            .fill(dot == number ? AppTheme.primary : AppTheme.secondaryLabel.opacity(0.25))
                            .frame(width: dot == number ? 16 : 6, height: 6)
                    }
                }
                .accessibilityHidden(true)
            }

            Text(step.title)
                .font(.title3.weight(.bold))
                .foregroundStyle(AppTheme.label)
                .accessibilityAddTraits(.isHeader)
            Text(step.message)
                .font(AppFont.subheadline)
                .foregroundStyle(AppTheme.secondaryLabel)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: AppSpacing.xs) {
                Button("略過導覽", action: onFinish)
                    .font(AppFont.subheadline)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .frame(minHeight: AppSpacing.minTouch)
                Spacer()
                if number > 0 {
                    Button("上一步") { index = number - 1 }
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                        .padding(.horizontal, AppSpacing.s)
                        .frame(minHeight: AppSpacing.minTouch)
                }
                Button {
                    if isLast { onFinish() } else { index = number + 1 }
                } label: {
                    Text(isLast ? "開始使用" : "下一步")
                        .font(AppFont.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, AppSpacing.xl)
                        .frame(minHeight: 40)
                        .background(Capsule().fill(AppTheme.primary))
                        .frame(minHeight: AppSpacing.minTouch)
                }
                .buttonStyle(PressableButtonStyle(scale: 0.95))
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, AppSpacing.l)
        .padding(.bottom, AppSpacing.s)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.regularMaterial)
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(light: 0xFFFFFF, dark: 0x24203C, lightAlpha: 0.7, darkAlpha: 0.6)))
                .shadow(color: .black.opacity(0.25), radius: 20, y: 12)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}

// MARK: - 第一次進入的歡迎頁

struct TutorialWelcomeSheet: View {
    var onStart: () -> Void
    var onLater: () -> Void

    private let features: [(icon: String, tint: Color, title: String, message: String)] = [
        ("bubble.left.and.bubble.right.fill", AppTheme.primary, "和 \(AppTheme.assistantName) 聊聊", "想說什麼都可以，聊完按「統整」整理重點。"),
        ("leaf.fill", Color(hex: 0x6B9E5E), "照顧你的小島", "每次統整小島都會長大，還能布置裝飾。"),
        ("lifepreserver.fill", AppTheme.secondary, "隨時找得到幫助", "聊天右上角的救生圈，列出可以馬上撥打的專線。")
    ]

    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)
            VStack(spacing: AppSpacing.xl) {
                VStack(spacing: AppSpacing.s) {
                    BreathingOrb(diameter: 72)
                        .frame(height: 110)
                    Text("歡迎來到你的小島")
                        .font(AppFont.title)
                        .foregroundStyle(AppTheme.label)
                        .accessibilityAddTraits(.isHeader)
                    Text("花 30 秒認識一下這裡")
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                }

                VStack(alignment: .leading, spacing: AppSpacing.l) {
                    ForEach(features, id: \.title) { feature in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: feature.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(feature.tint))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(feature.title)
                                    .font(AppFont.headline)
                                    .foregroundStyle(AppTheme.label)
                                Text(feature.message)
                                    .font(AppFont.subheadline)
                                    .foregroundStyle(AppTheme.secondaryLabel)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, AppSpacing.xs)

                Spacer(minLength: 0)

                VStack(spacing: AppSpacing.xs) {
                    PrimaryCapsuleButton(title: "開始導覽", action: onStart)
                    Button("之後再說", action: onLater)
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                        .frame(minHeight: AppSpacing.minTouch)
                }
            }
            .padding(.horizontal, AppSpacing.page + 4)
            .padding(.top, AppSpacing.xxl)
            .padding(.bottom, AppSpacing.l)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(AppRadius.sheet)
        .interactiveDismissDisabled()
    }
}
