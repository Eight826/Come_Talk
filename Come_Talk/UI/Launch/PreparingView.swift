//
//  PreparingView.swift
//  Come_Talk
//
//  登入後讀取個人資料時的等待畫面：跟著光圈吸氣、吐氣。
//

import SwiftUI

struct PreparingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            AmbientOrbBackground(palette: .automatic)

            VStack(spacing: AppSpacing.xxl) {
                Spacer()

                BreathingOrb(diameter: 170) {
                    breathCaption
                }

                VStack(spacing: AppSpacing.s) {
                    Text("正在準備你的小島")
                        .font(AppFont.title2)
                        .foregroundStyle(AppTheme.label)
                    Text("趁這幾秒，跟著光圈慢慢呼吸")
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                }
                .multilineTextAlignment(.center)

                Spacer()

                VStack(alignment: .leading, spacing: AppSpacing.m) {
                    statusRow(title: "登入成功", isDone: true)
                    statusRow(title: "讀取你的個人資料", isDone: false)
                }
                .padding(.horizontal, AppSpacing.xl)
                .padding(.vertical, AppSpacing.l)
                .glassSurface(cornerRadius: AppRadius.card)
                .padding(.bottom, 48)
            }
            .padding(.horizontal, AppSpacing.page)
        }
    }

    /// 每 4 秒切換「吸氣／吐氣」，與光球縮放節奏一致
    private var breathCaption: some View {
        TimelineView(.periodic(from: .now, by: 4)) { context in
            let inhale = Int(context.date.timeIntervalSinceReferenceDate / 4).isMultiple(of: 2)
            Text(reduceMotion ? "慢慢呼吸" : (inhale ? "吸氣" : "吐氣"))
                .font(AppFont.headline)
                .foregroundStyle(AppTheme.tertiary)
                .contentTransition(.opacity)
                .animation(.easeInOut(duration: 0.6), value: inhale)
        }
    }

    private func statusRow(title: String, isDone: Bool) -> some View {
        HStack(spacing: AppSpacing.m) {
            Group {
                if isDone {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppTheme.primary)
                } else {
                    ProgressView()
                        .controlSize(.small)
                        .tint(AppTheme.primary)
                }
            }
            .frame(width: 22, height: 22)

            Text(title)
                .font(AppFont.subheadline)
                .foregroundStyle(isDone ? AppTheme.secondaryLabel : AppTheme.label)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isDone ? "完成" : "進行中")
    }
}

#Preview {
    PreparingView()
}
