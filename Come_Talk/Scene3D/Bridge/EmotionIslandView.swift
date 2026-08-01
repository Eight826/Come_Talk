//
//  EmotionIslandView.swift
//  Come_Talk
//
//  情緒動態島核心區域 — SceneKit 3D 空島、蛋、吉祥物。
//

import SwiftUI

/// 情緒動態島 — 首頁中央主視覺（SceneKit）
struct EmotionIslandView: View {
    @Environment(IslandGrowthCoordinator.self) private var islandGrowth

    let isHatched: Bool
    let mascotMood: MascotMood

    var body: some View {
        IslandSceneView(
            isHatched: isHatched,
            mascotMood: mascotMood,
            displayBlocks: islandGrowth.displayBlocks,
            existingBlocks: islandGrowth.existingBlocksForDisplay,
            mergePhase: islandGrowth.mergePhase,
            satelliteBlocks: islandGrowth.satelliteBlocks,
            highlightBlocks: islandGrowth.highlightBlocks,
            isMergeAnimationActive: islandGrowth.isMergeAnimationActive
        )
        .frame(height: isHatched ? 280 : 320)
    }
}

#Preview("未孵化") {
    EmotionIslandView(isHatched: false, mascotMood: .normal)
        .environment(IslandGrowthCoordinator())
        .background(AppTheme.surface)
}

#Preview("已孵化") {
    EmotionIslandView(isHatched: true, mascotMood: .sad)
        .environment(IslandGrowthCoordinator())
        .background(AppTheme.surface)
}
