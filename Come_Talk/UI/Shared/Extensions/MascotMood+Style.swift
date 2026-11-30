//
//  MascotMood+Style.swift
//  Come_Talk
//
//  心情在介面上的代表色（打卡、歷史篩選、統整報告共用）。
//

import SwiftUI

extension MascotMood {
    var tint: Color {
        switch self {
        case .normal: AppTheme.tertiary
        case .happy: Color(hex: 0xFB923C)
        case .sad: AppTheme.secondary
        case .angry: Color(hex: 0xC2410C)
        }
    }
}
