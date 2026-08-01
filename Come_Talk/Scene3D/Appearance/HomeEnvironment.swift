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
        let colors = gradientColors
        return LinearGradient(
            colors: colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// 未孵化時的夢幻漸層（參考網頁版 dreamy-gradient）
    var dreamyGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: 0xFCE7F3), // 淡粉
                Color(hex: 0xE0F2FE), // 天藍
                Color(hex: 0xF3E8FF)  // 淡紫
            ],
            startPoint: UnitPoint(x: 0, y: 0),
            endPoint: UnitPoint(x: 1, y: 1)
        )
    }

    /// 環境光暈球體顏色（裝飾用）
    var ambientOrbColors: (primary: Color, secondary: Color) {
        if timeOfDay == .night {
            return (
                Color(hex: 0x6448B2).opacity(0.25),
                Color(hex: 0x005DA7).opacity(0.2)
            )
        }
        switch weather {
        case .sunny:
            return (
                Color(hex: 0xBAA3FF).opacity(0.2),
                Color(hex: 0xB7D3FF).opacity(0.2)
            )
        case .rainy:
            return (
                Color(hex: 0x9FC6FF).opacity(0.15),
                Color(hex: 0x747779).opacity(0.2)
            )
        case .cloudy:
            return (
                Color(hex: 0xD9DDE0).opacity(0.3),
                Color(hex: 0xB7D3FF).opacity(0.15)
            )
        }
    }

    // MARK: - Private

    private var gradientColors: [Color] {
        switch (timeOfDay, weather) {
        // 黑夜：深藍星空色調
        case (.night, .sunny):
            return [
                Color(hex: 0x0B0F10),
                Color(hex: 0x1D0054),
                Color(hex: 0x003563)
            ]
        case (.night, .rainy):
            return [
                Color(hex: 0x0B0F10),
                Color(hex: 0x1A1F2E),
                Color(hex: 0x2C3E50)
            ]
        case (.night, .cloudy):
            return [
                Color(hex: 0x0B0F10),
                Color(hex: 0x2C2F31),
                Color(hex: 0x381485).opacity(0.6)
            ]

        // 白天晴天：天藍色調
        case (.day, .sunny):
            return [
                Color(hex: 0xE0F2FE),
                Color(hex: 0xB7D3FF),
                Color(hex: 0xFCE7F3)
            ]
        // 白天雨天：灰藍色調
        case (.day, .rainy):
            return [
                Color(hex: 0xDFE3E6),
                Color(hex: 0x9FC6FF),
                Color(hex: 0xE5E9EB)
            ]
        // 白天陰天：柔和灰紫
        case (.day, .cloudy):
            return [
                Color(hex: 0xEEF1F3),
                Color(hex: 0xD9DDE0),
                Color(hex: 0xF3E8FF)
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
