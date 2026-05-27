//
//  MascotMood.swift
//  Come_Talk
//
//  後端模型：吉祥物表情狀態（對應像素圖資源）。
//

import SwiftUI

/// 吉祥物表情 — 待機與三種情緒
enum MascotMood: String, CaseIterable, Identifiable {
    case normal = "待機"
    case happy = "開心"
    case sad = "傷心"
    case angry = "生氣"

    var id: String { rawValue }

    /// Assets.xcassets 中的圖片名稱
    var assetName: String {
        switch self {
        case .normal: return "MascotNormal"
        case .happy: return "MascotHappy"
        case .sad: return "MascotSad"
        case .angry: return "MascotAngry"
        }
    }

    /// 測試面板用圖示
    var systemImageName: String {
        switch self {
        case .normal: return "moon.zzz.fill"
        case .happy: return "face.smiling.fill"
        case .sad: return "cloud.rain.fill"
        case .angry: return "flame.fill"
        }
    }
}
