//
//  CrisisDetector.swift
//  Come_Talk
//
//  客戶端危機關鍵字偵測：觸發後才將危機協議注入 Gemini system instruction。
//

import Foundation

enum CrisisDetector {
    /// 繁中危機相關片語（子字串比對，已 lowercased）。
    private static let crisisPhrases: [String] = [
        "自殺", "自殘", "傷害自己", "傷害他人", "不想活", "活不下去",
        "結束生命", "了結", "尋死", "吞藥", "割腕", "跳樓", "想死",
        "去死", "殺了自己", "殺人", "暴力威脅", "傷害別人",
        "撐不下去", "沒有希望", "完全絕望", "不如死了", "了結生命",
    ]

    static func indicatesCrisis(in text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return false }
        return crisisPhrases.contains { normalized.contains($0) }
    }

    static func indicatesCrisis(in messages: [ChatMessage]) -> Bool {
        messages.contains { $0.sender == .user && indicatesCrisis(in: $0.text) }
    }
}
