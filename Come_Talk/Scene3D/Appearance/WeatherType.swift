//
//  WeatherType.swift
//  Come_Talk
//
//  後端模型：天氣狀態，用來映射使用者的情緒氛圍。
//

import SwiftUI

/// 情緒天氣列舉 — 反映使用者當下的心理氛圍，驅動首頁背景與天氣特效
/// 與吉祥物表情（`MascotMood`）為獨立維度，不互相連動
enum WeatherType: String, CaseIterable, Identifiable {
    case sunny = "晴天"
    case rainy = "雨天"
    case cloudy = "陰天"

    var id: String { rawValue }

    /// 天氣對應的系統圖示名稱（供 UI 或除錯面板使用）
    var systemImageName: String {
        switch self {
        case .sunny: return "sun.max.fill"
        case .rainy: return "cloud.rain.fill"
        case .cloudy: return "cloud.fill"
        }
    }
}
