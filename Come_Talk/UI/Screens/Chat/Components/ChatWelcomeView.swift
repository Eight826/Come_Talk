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

    @Environment(\.colorScheme) private var colorScheme

    private let starters: [(text: String, icon: String)] = [
        ("今天有點累", "IslandMoon"),
        ("人際關係好煩", "IslandHeart"),
        ("壓力好大", "IslandRain"),
        ("只是想隨便聊聊", "IslandBubble")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.l) {
                VStack(spacing: AppSpacing.m) {
                    Image(colorScheme == .dark ? "AriaShoreNight" : "AriaShoreDay")
                        .resizable()
                        .frame(height: 172)
                        .overlay(alignment: .bottom) {
                            AriaPortrait()
                                .frame(width: 108, height: 108)
                                .padding(.bottom, 28)
                        }
                        .padding(.horizontal, -AppSpacing.page)
                        .accessibilityHidden(true)
                    Text("嗨，我是 \(AppTheme.assistantName)")
                        .font(AppFont.title)
                        .foregroundStyle(IslandStyle.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("不用想好怎麼說。挑一個開頭，或直接打字，我們慢慢聊。")
                        .font(AppFont.subheadline)
                        .foregroundStyle(IslandStyle.muted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, AppSpacing.xl)
                }

                VStack(spacing: 0) {
                    ForEach(starters, id: \.text) { starter in
                        Button { onPickStarter(starter.text) } label: {
                            HStack(spacing: 14) {
                                Image(starter.icon)
                                    .resizable().scaledToFit()
                                    .frame(width: 24, height: 24)
                                    .accessibilityHidden(true)
                                Text(starter.text)
                                    .font(AppFont.subheadline)
                                    .foregroundStyle(IslandStyle.ink)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(IslandStyle.muted)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableButtonStyle(scale: 0.96))
                        if starter.text != starters.last?.text {
                            Divider().padding(.leading, 54).padding(.trailing, 16)
                        }
                    }
                }
                .islandCard()
                .tutorialTarget(.chatStarters)

                (Text("如果你有立即的危險，請按右上角的 ") + Text("救生圈").bold().foregroundColor(AppTheme.secondary) + Text("。\n聊完按「統整」，\(AppTheme.assistantName) 會幫你整理重點。"))
                    .font(.caption)
                    .foregroundStyle(IslandStyle.muted)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, AppSpacing.page)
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
