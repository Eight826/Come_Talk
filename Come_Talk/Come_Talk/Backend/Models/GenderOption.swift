//
//  GenderOption.swift
//  Come_Talk
//

import Foundation

enum GenderOption: String, CaseIterable, Identifiable, Codable {
    case male
    case female
    case other
    case preferNotToSay

    var id: String { rawValue }

    var label: String {
        switch self {
        case .male: "男"
        case .female: "女"
        case .other: "其他"
        case .preferNotToSay: "不願透露"
        }
    }
}
