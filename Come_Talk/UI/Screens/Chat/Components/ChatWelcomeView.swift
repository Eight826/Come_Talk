//
//  ChatWelcomeView.swift
//  Come_Talk
//
//  聊天開場：還沒有任何訊息時，Aria 打招呼並提供幾個開頭。
//  點開頭等同使用者自己送出那句話，AI 連線方式不變。
//

import SwiftUI

struct ChatWelcomeView: View {
    var onPickStarter: (String) -> Void

    private let starters: [(text: String, tint: Color)] = [
        ("今天有點累", AppTheme.tertiary),
        ("人際關係好煩", AppTheme.secondary),
        ("壓力好大", Color(hex: 0xFB923C)),
        ("只是想隨便聊聊", AppTheme.primary)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.xxl) {
                VStack(spacing: AppSpacing.m) {
                    BreathingOrb(diameter: 96)
                        .frame(height: 140)
                    Text("嗨，我是 \(AppTheme.assistantName)")
                        .font(AppFont.title)
                        .foregroundStyle(AppTheme.label)
                        .accessibilityAddTraits(.isHeader)
                    Text("不用想好怎麼說。挑一個開頭，或直接打字，我們慢慢聊。")
                        .font(AppFont.subheadline)
                        .foregroundStyle(AppTheme.secondaryLabel)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, AppSpacing.xl)
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                    ForEach(starters, id: \.text) { starter in
                        Button { onPickStarter(starter.text) } label: {
                            HStack(spacing: AppSpacing.s) {
                                Circle().fill(starter.tint).frame(width: 8, height: 8)
                                Text(starter.text)
                                    .font(AppFont.subheadline)
                                    .foregroundStyle(AppTheme.label)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 14)
                            .frame(minHeight: 56)
                            .glassSurface(cornerRadius: 18, shadow: false)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableButtonStyle(scale: 0.96))
                    }
                }
                .tutorialTarget(.chatStarters)

                (Text("如果你有立即的危險，請按右上角的 ") + Text("救生圈").bold().foregroundColor(AppTheme.secondary) + Text("。\n聊完按「統整」，\(AppTheme.assistantName) 會幫你整理重點。"))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryLabel)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, AppSpacing.page)
            .padding(.top, AppSpacing.xxl)
            .padding(.bottom, AppSpacing.l)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }
}

#Preview {
    ChatWelcomeView(onPickStarter: { _ in })
        .background(AmbientOrbBackground())
}
