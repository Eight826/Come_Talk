//
//  AppTab.swift
//  Come_Talk
//
//  底部分頁導覽的分頁型別。
//

import SwiftUI

enum AppTab: CaseIterable {
    case home
    case history
    case profile

    var icon: String {
        switch self {
        case .home: "house.fill"
        case .history: "clock.arrow.circlepath"
        case .profile: "person.fill"
        }
    }

    var title: String {
        switch self {
        case .home: "首頁"
        case .history: "歷史"
        case .profile: "個人"
        }
    }
}
