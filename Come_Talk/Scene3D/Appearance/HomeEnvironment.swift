//
//  HomeEnvironment.swift
//  Come_Talk
//
//  後端模型：首頁環境狀態的組合邏輯（背景色、覆蓋層等）。
//  將 UI 計算從 View 中抽離，方便日後串接 API 或 Unity。
//

import SwiftUI

/// 首頁環境狀態 — 封裝 weather 與 timeOfDay 的視覺衍生屬性
struct HomeEnvironment {
    var weather: WeatherType
    var timeOfDay: TimeOfDay

    // MARK: - 背景漸層色

    /// 主背景漸層（左上 → 右下），會隨天氣與時段平滑切換
    var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: gradientColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// 未孵化時的夢幻漸層 — 偏暖粉紫→淡橘
    var dreamyGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: 0xF8E8F0),
                Color(hex: 0xFFE8D6),
                Color(hex: 0xEDE4F8)
            ],
            startPoint: UnitPoint(x: 0, y: 0),
            endPoint: UnitPoint(x: 1, y: 1)
        )
    }

    /// 環境光暈球體顏色（裝飾用，低飽和）
    var ambientOrbColors: (primary: Color, secondary: Color) {
        if timeOfDay == .night {
            return (
                Color(hex: 0x6A52A8).opacity(0.18),
                Color(hex: 0x3D6898).opacity(0.14)
            )
        }
        switch weather {
        case .sunny:
            return (
                Color(hex: 0xC4B0E8).opacity(0.14),
                Color(hex: 0xFFD4B8).opacity(0.16)
            )
        case .rainy:
            return (
                Color(hex: 0x98B8D8).opacity(0.12),
                Color(hex: 0x8A9098).opacity(0.14)
            )
        case .cloudy:
            return (
                Color(hex: 0xD0D4D8).opacity(0.22),
                Color(hex: 0xC8D8E8).opacity(0.12)
            )
        }
    }

    // MARK: - Private

    /// 整體降低飽和度並加入暖色過渡
    private var gradientColors: [Color] {
        switch (timeOfDay, weather) {
        case (.night, .sunny):
            return [
                Color(hex: 0x0E1218),
                Color(hex: 0x221848),
                Color(hex: 0x1A3A58)
            ]
        case (.night, .rainy):
            return [
                Color(hex: 0x0E1218),
                Color(hex: 0x1C2230),
                Color(hex: 0x283848)
            ]
        case (.night, .cloudy):
            return [
                Color(hex: 0x0E1218),
                Color(hex: 0x2A2E32),
                Color(hex: 0x3A2870).opacity(0.55)
            ]

        case (.day, .sunny):
            return [
                Color(hex: 0xE4F0FA),
                Color(hex: 0xE8DCF8),
                Color(hex: 0xFFE6CC)
            ]
        case (.day, .rainy):
            return [
                Color(hex: 0xE2E6EA),
                Color(hex: 0xC8D8EA),
                Color(hex: 0xE8EAEC)
            ]
        case (.day, .cloudy):
            return [
                Color(hex: 0xECEEF0),
                Color(hex: 0xD8DCE0),
                Color(hex: 0xEDE6F6)
            ]
        }
    }
}

// MARK: - Color Hex 擴充

extension Color {
    /// 從 24 位元 RGB 十六進位建立 Color（不含 Alpha）
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
