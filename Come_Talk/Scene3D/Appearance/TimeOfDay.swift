//
//  TimeOfDay.swift
//  Come_Talk
//
//  後端模型：一天中的時段，影響背景色調與氛圍。
//

import Foundation

/// 時段列舉 — 控制首頁背景的日夜漸層
enum TimeOfDay: String, CaseIterable, Identifiable {
    case day = "白天"
    case night = "黑夜"

    var id: String { rawValue }
}
