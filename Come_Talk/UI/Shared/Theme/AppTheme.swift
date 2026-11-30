//
//  AppTheme.swift
//  Come_Talk
//
//  前端主題：對應網頁版 Tailwind 設計系統的色彩與字體常數。
//

import SwiftUI
import UIKit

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

    // MARK: - 新版設計系統（Apple 風格 + 療癒光球）

    /// 主要文字（淺色 onSurface／深色 F2F0F7）
    static let label = Color(light: 0x2C2F31, dark: 0xF2F0F7)
    /// 次要文字（淺色 onSurfaceVariant／深色 B9B4C8）
    static let secondaryLabel = Color(light: 0x595C5E, dark: 0xB9B4C8)
    /// 主色文字與圖示（深色模式改用較亮的粉）
    static let accent = Color(light: 0xA02D70, dark: 0xF3A5CC)
    /// 分隔線
    static let separator = Color(light: 0x2C2F31, dark: 0xFFFFFF, lightAlpha: 0.08, darkAlpha: 0.1)
    /// 危險操作（登出、刪除）
    static let destructive = Color(light: 0xB3261E, dark: 0xFF8A80)

    /// 進度條漸層 F472B6 → FB923C
    static let progressGradient = LinearGradient(
        colors: [Color(hex: 0xF472B6), Color(hex: 0xFB923C)],
        startPoint: .leading,
        endPoint: .trailing
    )

    /// 品牌字漸層
    static let brandGradient = LinearGradient(
        colors: [primary, tertiary, secondary],
        startPoint: .leading,
        endPoint: .trailing
    )
}

// MARK: - 字級（對應 Apple 動態字級）

enum AppFont {
    static let largeTitle = Font.largeTitle.weight(.bold)        // 34
    static let title = Font.title.weight(.bold)                  // 28
    static let title2 = Font.title2.weight(.bold)                // 22
    static let headline = Font.headline                          // 17 semibold
    static let body = Font.body                                  // 17
    static let callout = Font.callout                            // 16
    static let subheadline = Font.subheadline                    // 15
    static let footnote = Font.footnote                          // 13
    static let caption = Font.caption2.weight(.semibold)         // 11
}

// MARK: - 間距與圓角

enum AppSpacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 28
    /// 頁面左右邊距
    static let page: CGFloat = 20
    /// 最小觸控尺寸
    static let minTouch: CGFloat = 44
}

enum AppRadius {
    static let small: CGFloat = 14
    static let card: CGFloat = 22
    static let sheet: CGFloat = 28
}

// MARK: - 動態

enum AppMotion {
    /// 一般轉場
    static let standard = Animation.spring(response: 0.42, dampingFraction: 0.86)
    /// 按壓回饋
    static let press = Animation.spring(response: 0.25, dampingFraction: 0.7)
    /// 呼吸節奏（吸 4 秒、吐 4 秒）
    static let breath = Animation.easeInOut(duration: 4).repeatForever(autoreverses: true)
}

// MARK: - 淺／深色自動切換顏色

extension Color {
    init(light: UInt32, dark: UInt32, lightAlpha: CGFloat = 1, darkAlpha: CGFloat = 1) {
        self.init(uiColor: UIColor { trait in
            let isDark = trait.userInterfaceStyle == .dark
            let hex = isDark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: isDark ? darkAlpha : lightAlpha
            )
        })
    }
}
