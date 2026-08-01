//
//  AppTheme.swift
//  Come_Talk
//
//  前端主題：對應網頁版 Tailwind 設計系統的色彩與字體常數。
//

import SwiftUI

/// App 設計系統常數（參考網頁版 Material Design 色票）
enum AppTheme {
    // Primary 系列
    static let primary = Color(hex: 0xA02D70)
    static let primaryDim = Color(hex: 0x912063)
    static let primaryFixedDim = Color(hex: 0xE666AA)
    static let onSurface = Color(hex: 0x2C2F31)
    static let onSurfaceVariant = Color(hex: 0x595C5E)

    // Secondary / Tertiary
    static let secondary = Color(hex: 0x005DA7)
    static let secondaryContainer = Color(hex: 0xB7D3FF)
    static let tertiary = Color(hex: 0x6448B2)
    static let tertiaryContainer = Color(hex: 0xBAA3FF)
    static let primaryContainer = Color(hex: 0xF673B7)

    // Surface
    static let surface = Color(hex: 0xF5F7F9)
    static let surfaceBright = Color(hex: 0xF5F7F9)
    static let surfaceContainerLowest = Color.white

    // Chat
    static let assistantName = "Aria"

    // 標題字距（對應 tracking-tight / uppercase header）
    static let headerTracking: CGFloat = 2
}
