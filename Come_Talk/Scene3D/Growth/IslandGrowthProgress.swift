//
//  IslandGrowthProgress.swift
//  Come_Talk
//
//  以統整次數推導小島等級與 XP 進度（首頁成長卡用）。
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

    static func from(sessionCount: Int) -> IslandGrowthProgress {
        let totalXP = max(sessionCount, 0) * xpPerSession
        let level = totalXP / xpPerLevel + 1
        let xpIntoLevel = totalXP % xpPerLevel
        return IslandGrowthProgress(
            level: level,
            xpIntoLevel: xpIntoLevel,
            xpPerLevel: xpPerLevel
        )
    }
}
