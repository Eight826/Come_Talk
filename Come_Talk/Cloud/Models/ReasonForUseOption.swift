//
//  ReasonForUseOption.swift
//  Come_Talk
//

import Foundation

enum ReasonForUseOption: String, CaseIterable, Identifiable, Codable {
    case friendRecommendation
    case counselingNeed
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .friendRecommendation: "因為朋友推薦"
        case .counselingNeed: "因為有心理諮商需求"
        case .other: "其他"
        }
    }
}
