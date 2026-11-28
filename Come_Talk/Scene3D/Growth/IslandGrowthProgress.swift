//
//  IslandGrowthProgress.swift
//  Come_Talk
//
//  以 XP 推導小島等級與進度（首頁成長卡用）。統整 +50 XP，任務獎勵另計。
//

import Foundation

struct IslandGrowthProgress: Equatable {
    let level: Int
    let xpIntoLevel: Int
    let xpPerLevel: Int

    var xpToNextLevel: Int {
        max(xpPerLevel - xpIntoLevel, 0)
    }

    var fraction: Double {
        guard xpPerLevel > 0 else { return 0 }
        return min(max(Double(xpIntoLevel) / Double(xpPerLevel), 0), 1)
    }

    static let xpPerSession = 50
    static let xpPerLevel = 100

    /// 舊算法：僅以統整次數推導（island/state 不存在時的退回值）。
    static func from(sessionCount: Int) -> IslandGrowthProgress {
        from(xp: max(sessionCount, 0) * xpPerSession)
    }

    /// 以 island/state.xp 推導：等級 = xp / 100 + 1。
    static func from(xp: Int) -> IslandGrowthProgress {
        let totalXP = max(xp, 0)
        let level = totalXP / xpPerLevel + 1
        let xpIntoLevel = totalXP % xpPerLevel
        return IslandGrowthProgress(
            level: level,
            xpIntoLevel: xpIntoLevel,
            xpPerLevel: xpPerLevel
        )
    }
}
