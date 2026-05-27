//
//  AppTab.swift
//  Come_Talk
//
//  底部分頁導覽的分頁型別。
//

import SwiftUI

enum AppTab: CaseIterable {
    case home
    case records
    case profile

    var icon: String {
        switch self {
        case .home: "house.fill"
        case .records: "clock.arrow.circlepath"
        case .profile: "person.fill"
        }
    }

    var title: String {
        switch self {
        case .home: "首頁"
        case .records: "歷史"
        case .profile: "Profile"
        }
    }
}
