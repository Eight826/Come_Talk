//
//  IslandSceneColors.swift
//  Come_Talk
//
//  SceneKit 材質用色票（島嶼自然地形 + 角色／特效保留粉紫）。
//

import UIKit

enum IslandSceneColors {
    // MARK: - Terrain

    static let grassTop = UIColor(red: 0.46, green: 0.72, blue: 0.38, alpha: 1)
    static let dirtSide = UIColor(red: 0.54, green: 0.38, blue: 0.24, alpha: 1)
    static let dirtBottom = UIColor(red: 0.38, green: 0.25, blue: 0.16, alpha: 1)
    static let pathTop = UIColor(red: 0.72, green: 0.58, blue: 0.40, alpha: 1)

    /// 併入／高亮：暖黃嫩綠（陽光掃過新地）
    static let highlightTop = UIColor(red: 0.86, green: 0.88, blue: 0.46, alpha: 1)
    static let highlightSide = UIColor(red: 0.70, green: 0.60, blue: 0.34, alpha: 1)
    static let approachGlow = UIColor(red: 0.95, green: 0.88, blue: 0.42, alpha: 0.35)

    /// 放置模式：合法空地頂面微亮
    static let placementCandidateTop = UIColor(red: 0.58, green: 0.82, blue: 0.52, alpha: 1)
    static let placementCandidateEmission = UIColor(red: 0.95, green: 1.0, blue: 0.7, alpha: 0.18)

    // MARK: - Decorations（軟陶土風 — 啞光圓潤）

    static let trunkBrown = UIColor(red: 0.48, green: 0.34, blue: 0.22, alpha: 1)
    static let foliageGreen = UIColor(red: 0.38, green: 0.62, blue: 0.40, alpha: 1)
    static let woodSeat = UIColor(red: 0.66, green: 0.48, blue: 0.32, alpha: 1)
    static let lampMetal = UIColor(red: 0.42, green: 0.44, blue: 0.46, alpha: 1)
    static let lampGlow = UIColor(red: 1.0, green: 0.90, blue: 0.62, alpha: 1)

    // MARK: - Egg / mascot FX

    static let primaryFixedDim = UIColor(red: 0xE6 / 255, green: 0x66 / 255, blue: 0xAA / 255, alpha: 1)
    static let eggGlow = UIColor(red: 0xD8 / 255, green: 0xB4 / 255, blue: 0xFE / 255, alpha: 1)
    static let eggBlue = UIColor(red: 0x9F / 255, green: 0xC6 / 255, blue: 0xFF / 255, alpha: 1)
    static let eggHeroBase = UIColor(red: 0.98, green: 0.72, blue: 0.92, alpha: 1)
    static let eggHeroGlow = UIColor(red: 1.0, green: 0.82, blue: 0.95, alpha: 1)
    static let mascotClayBody = UIColor(red: 0.82, green: 0.70, blue: 0.88, alpha: 1)

    // MARK: - Mascot moods

    static let mascotNormalBody = UIColor(red: 0.85, green: 0.72, blue: 0.95, alpha: 1)
    static let mascotNormalShade = UIColor(red: 0.72, green: 0.55, blue: 0.88, alpha: 1)
    static let mascotBlush = UIColor(red: 0.95, green: 0.55, blue: 0.72, alpha: 1)

    static let mascotHappyBody = UIColor(red: 1.0, green: 0.86, blue: 0.28, alpha: 1)
    static let mascotHappyShade = UIColor(red: 0.95, green: 0.62, blue: 0.18, alpha: 1)

    static let mascotSadBody = UIColor(red: 0.42, green: 0.62, blue: 0.95, alpha: 1)
    static let mascotSadBelly = UIColor(red: 0.72, green: 0.88, blue: 1.0, alpha: 1)
    static let mascotSadCloud = UIColor(red: 0.55, green: 0.58, blue: 0.65, alpha: 1)

    static let mascotAngryBody = UIColor(red: 0.95, green: 0.32, blue: 0.22, alpha: 1)
    static let mascotAngryFlame = UIColor(red: 1.0, green: 0.72, blue: 0.18, alpha: 1)
    static let mascotAngryCore = UIColor(red: 1.0, green: 0.90, blue: 0.45, alpha: 1)

    static let mascotFace = UIColor(red: 0.12, green: 0.10, blue: 0.14, alpha: 1)
    static let mascotMouthInner = UIColor(red: 0.55, green: 0.18, blue: 0.22, alpha: 1)
}
