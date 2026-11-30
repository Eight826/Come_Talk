//
//  AppTab.swift
//  Come_Talk
//
//  底部分頁導覽的分頁型別。
//

import SwiftUI

enum AppTab: CaseIterable {
    case home
    case tasks
    case chat
    case history
    case profile

    /// 切換時保留狀態的分頁（聊天除外）
    static let persistentTabs: [AppTab] = [.home, .tasks, .history, .profile]

    var icon: String {
        switch self {
        case .home: "house"
        case .tasks: "checklist"
        case .chat: "bubble.left.and.bubble.right"
        case .history: "clock"
        case .profile: "person"
        }
    }

    var selectedIcon: String {
        switch self {
        case .home: "house.fill"
        case .tasks: "checklist"
        case .chat: "bubble.left.and.bubble.right.fill"
        case .history: "clock.fill"
        case .profile: "person.fill"
        }
    }

    var title: String {
        switch self {
        case .home: "首頁"
        case .tasks: "任務"
        case .chat: "聊天"
        case .history: "歷史"
        case .profile: "個人"
        }
    }
}
