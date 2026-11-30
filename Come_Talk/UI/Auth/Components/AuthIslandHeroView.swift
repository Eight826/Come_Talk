//
//  AuthIslandHeroView.swift
//  Come_Talk
//
//  登入頁主視覺 — 初始島與蛋，慢速自轉。
//  小尺寸展示用 30fps + 2x 反鋸齒，降低耗電。
//

import SceneKit
import SwiftUI

struct AuthIslandHeroView: View {
    var height: CGFloat = 220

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
            autoRotate: true,
            preferredFramesPerSecond: 30,
            antialiasingMode: .multisampling2X
        )
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
        .accessibilityLabel("Come Talk 初始小島")
    }
}

#Preview {
    ZStack {
        AmbientOrbBackground()
        AuthIslandHeroView()
    }
}
