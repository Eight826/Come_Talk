//
//  MascotMood.swift
//  Come_Talk
//
//  後端模型：吉祥物表情狀態（對應 Models/*.usdz）。
//

import SwiftUI

/// 吉祥物表情 — 待機與三種情緒
enum MascotMood: String, CaseIterable, Identifiable {
    case normal = "待機"
    case happy = "開心"
    case sad = "傷心"
    case angry = "生氣"

    var id: String { rawValue }

    /// Gemini 結構化輸出與 JSON 解析用的穩定 key
    var schemaKey: String {
        switch self {
        case .normal: return "normal"
        case .happy: return "happy"
        case .sad: return "sad"
        case .angry: return "angry"
        }
    }

    init?(schemaKey: String) {
        switch schemaKey.lowercased() {
        case "normal": self = .normal
        case "happy": self = .happy
        case "sad": self = .sad
        case "angry": self = .angry
        default: return nil
        }
    }

    /// Scene3D/Characters/Models 內的 USDZ 資源名（不含副檔名）
    var usdzResourceName: String {
        switch self {
        case .normal: return "MascotNormal"
        case .happy: return "MascotHappy"
        case .sad: return "MascotSad"
        case .angry: return "MascotAngry"
        }
    }

    /// 舊像素圖名稱（Assets.xcassets 備用）
    var assetName: String { usdzResourceName }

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
