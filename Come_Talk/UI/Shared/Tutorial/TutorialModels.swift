//
//  TutorialModels.swift
//  Come_Talk
//
//  教學導覽：每一頁第一次進入時，用聚光燈依序介紹重要元件。
//  看過的頁面記在本機（UserDefaults），可從個人頁「重新觀看教學」重置。
//

import SwiftUI

/// 有導覽的頁面
enum TutorialPage: String, CaseIterable {
    case home, tasks, chat, history, profile

    init(tab: AppTab) {
        switch tab {
        case .home: self = .home
        case .tasks: self = .tasks
        case .chat: self = .chat
        case .history: self = .history
        case .profile: self = .profile
        }
    }

    var steps: [TutorialStep] {
        switch self {
        case .home:
            [
                TutorialStep(target: .homeIsland, title: "這是你的心情小島",
                             message: "拖曳可以旋轉、雙指縮放。每次和 \(AppTheme.assistantName) 聊完並統整，小島就會長大一點。", cornerRadius: 32),
                TutorialStep(target: .homeLevel, title: "等級與經驗值",
                             message: "統整和任務都會帶來 XP，升級後會解鎖新的裝飾物。"),
                TutorialStep(target: .homeToday, title: "今天的小目標",
                             message: "心情打卡、每日任務、上次統整，一眼看完。點一下就能前往。"),
                TutorialStep(target: .homeDecorations, title: "布置你的小島",
                             message: "先點一個裝飾，再點島上的格子放置；點已放好的可以收回，長按可以旋轉。"),
                TutorialStep(target: .chatOrb, title: "想說話時，點這裡",
                             message: "點下方的「聊天」就能找到 \(AppTheme.assistantName)。聊天時導覽列會收起，讓你專心說。", cornerRadius: 14)
            ]
        case .tasks:
            [
                TutorialStep(target: .tasksSummary, title: "今天的進度",
                             message: "完成幾個任務、還有多少 XP 可以領，都在這裡。"),
                TutorialStep(target: .tasksCheckin, title: "心情打卡",
                             message: "每天選一個最接近的心情。一天一次，會記錄下來。"),
                TutorialStep(target: .tasksDaily, title: "完成就能領取",
                             message: "任務完成後按「領取」，XP 會加到小島上；還沒完成的可以直接「去聊聊」。"),
                TutorialStep(target: .tasksMilestone, title: "成長里程碑",
                             message: "長期目標，累積統整次數就會慢慢達成。")
            ]
        case .chat:
            [
                TutorialStep(target: .chatStarters, title: "不知道怎麼開口？",
                             message: "點一個開頭，\(AppTheme.assistantName) 會接著問你。也可以直接打字。"),
                TutorialStep(target: .chatInput, title: "打字或說話",
                             message: "左邊的麥克風可以用語音輸入，打完按右邊送出。", cornerRadius: 26),
                TutorialStep(target: .chatHelp, title: "需要幫忙時",
                             message: "感到不安全或很痛苦時，點救生圈，會列出可以馬上撥打的專線。", cornerRadius: 22),
                TutorialStep(target: .chatSummarize, title: "聊完按「統整」",
                             message: "\(AppTheme.assistantName) 會整理這次的重點並存到歷史，小島也會因此成長。", cornerRadius: 22)
            ]
        case .history:
            [
                TutorialStep(target: .historyWeek, title: "這 7 天的心情",
                             message: "每個小角色是一天，表情就是那天統整時的心情。"),
                TutorialStep(target: .historyFilter, title: "依心情篩選",
                             message: "只想看開心或傷心的日子？點上面的標籤就好。", cornerRadius: 18),
                TutorialStep(target: .historyFirstRow, title: "打開一份統整",
                             message: "點一下閱讀完整報告；長按可以刪除。", cornerRadius: 20)
            ]
        case .profile:
            [
                TutorialStep(target: .profileIdentity, title: "你的資料",
                             message: "按「編輯」可以修改暱稱、年紀等資料。"),
                TutorialStep(target: .profileAppearance, title: "外觀",
                             message: "淺色、深色，或跟著手機設定切換。"),
                TutorialStep(target: .profileReplay, title: "隨時重看教學",
                             message: "忘了怎麼用？從這裡可以把每一頁的導覽再看一次。", cornerRadius: 12)
            ]
        }
    }
}

/// 導覽要聚焦的元件
enum TutorialTarget: Hashable {
    case homeIsland, homeLevel, homeToday, homeDecorations, chatOrb
    case tasksSummary, tasksCheckin, tasksDaily, tasksMilestone
    case chatStarters, chatInput, chatHelp, chatSummarize
    case historyWeek, historyFilter, historyFirstRow
    case profileIdentity, profileAppearance, profileReplay
}

struct TutorialStep: Equatable {
    let target: TutorialTarget
    let title: String
    let message: String
    var cornerRadius: CGFloat = AppRadius.card
}

/// 記錄哪些導覽看過了
@MainActor
@Observable
final class TutorialCenter {
    private static let welcomeKey = "tutorial.welcomeSeen"
    private static func pageKey(_ page: TutorialPage) -> String { "tutorial.seen.\(page.rawValue)" }

    private(set) var hasSeenWelcome: Bool
    private var seenPages: Set<TutorialPage>

    init() {
        let defaults = UserDefaults.standard
        hasSeenWelcome = defaults.bool(forKey: Self.welcomeKey)
        seenPages = Set(TutorialPage.allCases.filter { defaults.bool(forKey: Self.pageKey($0)) })
    }

    func hasSeen(_ page: TutorialPage) -> Bool {
        seenPages.contains(page)
    }

    func markWelcomeSeen() {
        hasSeenWelcome = true
        UserDefaults.standard.set(true, forKey: Self.welcomeKey)
    }

    func markSeen(_ page: TutorialPage) {
        seenPages.insert(page)
        UserDefaults.standard.set(true, forKey: Self.pageKey(page))
    }

    /// 「重新觀看教學」：全部重來
    func resetAll() {
        hasSeenWelcome = false
        seenPages = []
        UserDefaults.standard.removeObject(forKey: Self.welcomeKey)
        for page in TutorialPage.allCases {
            UserDefaults.standard.removeObject(forKey: Self.pageKey(page))
        }
    }
}
