//
//  AuthIslandHeroView.swift
//  Come_Talk
//
//  登入頁中央主視覺 — 初始島與蛋；自動慢速自轉。
//

import SwiftUI

struct AuthIslandHeroView: View {
    var height: CGFloat = 280

    var body: some View {
        IslandSceneView(
            isHatched: false,
            mascotMood: .normal,
            displayBlocks: IslandLayoutBuilder.baseBlocks,
            existingBlocks: IslandLayoutBuilder.baseBlocks,
            scenerySessionCount: 0,
            mergePhase: .idle,
            satelliteBlocks: [],
            highlightBlocks: [],
            isMergeAnimationActive: false,
            allowsUserInteraction: false,
            autoRotate: true
        )
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
        .accessibilityLabel("Come Talk 初始小島")
    }
}

#Preview {
    ZStack {
        AppTheme.surface.ignoresSafeArea()
        AuthIslandHeroView()
    }
}
