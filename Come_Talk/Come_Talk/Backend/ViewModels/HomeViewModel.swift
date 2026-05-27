//
//  HomeViewModel.swift
//  Come_Talk
//
//  首頁狀態 — 依登入與 chat_history 決定吉祥物孵化與待機表情。
//

import Foundation

@MainActor
@Observable
final class HomeViewModel {
    var isHatched = false
    var mascotMood: MascotMood = .normal
    var weather: WeatherType = .sunny
    var timeOfDay: TimeOfDay = .day
    private(set) var isLoadingMascotState = false

    private let chatHistoryRepository = ChatHistoryRepository()

    /// 依使用者歷史紀錄更新孵化狀態：有 chat_history → 孵化並 normal 待機，否則顯示蛋。
    func refreshMascotState(userId: String?) async {
        guard let userId else {
            isHatched = false
            return
        }

        guard FirebaseBootstrap.isConfigured else {
            isHatched = false
            return
        }

        isLoadingMascotState = true
        defer { isLoadingMascotState = false }

        do {
            let hasHistory = try await chatHistoryRepository.hasAnyHistory(userId: userId)
            if hasHistory {
                isHatched = true
                mascotMood = .normal
            } else {
                isHatched = false
            }
        } catch {
            isHatched = false
        }
    }
}
