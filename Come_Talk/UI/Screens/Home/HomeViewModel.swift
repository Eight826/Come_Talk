//
//  HomeViewModel.swift
//  Come_Talk
//
//  首頁狀態 — 天氣、時段、暱稱與連續天數。
//

import Foundation

@MainActor
@Observable
final class HomeViewModel {
    var mascotMood: MascotMood = .normal
    var weather: WeatherType = .sunny
    var timeOfDay: TimeOfDay = .day
    var displayName: String?
    var streakDays = 0
    /// 最近一次統整時間（近 30 天內）
    var lastSummaryDate: Date?

    private static let streakLookbackDays = 30

    private let userRepository = UserRepository()
    private let chatHistoryRepository = ChatHistoryRepository()

    var islandTitle: String {
        if let displayName, !displayName.isEmpty {
            return "\(displayName)的小島"
        }
        return "我的小島"
    }

    /// 依時段問候，例如「晚安，小晴」
    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let base: String
        switch hour {
        case 5..<11: base = "早安"
        case 11..<18: base = "午安"
        default: base = "晚安"
        }
        if let displayName, !displayName.isEmpty {
            return "\(base)，\(displayName)"
        }
        return base
    }

    /// 「今天」「昨天」「3 天前」
    var lastSummaryText: String {
        guard let date = lastSummaryDate else { return "還沒有" }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: Date())).day ?? 0
        switch days {
        case ..<1: return "今天"
        case 1: return "昨天"
        default: return "\(days) 天前"
        }
    }

    func loadHomeProfile(userId: String?) async {
        guard let userId else { return }
        await loadDisplayName(userId: userId)
        await loadStreak(userId: userId)
    }

    private func loadDisplayName(userId: String) async {
        do {
            let profile = try await userRepository.fetchProfile(userId: userId)
            if let name = profile?.displayName?.trimmingCharacters(in: .whitespacesAndNewlines),
               !name.isEmpty {
                displayName = name
            }
        } catch {
            // 標題可退回「我的小島」，不阻斷首頁。
        }
    }

    private func loadStreak(userId: String) async {
        guard FirebaseBootstrap.isConfigured else { return }
        do {
            // 只需近 30 天即可判斷連續天數（連續超過 30 天時顯示上限 30）
            let since = Calendar.current.date(
                byAdding: .day,
                value: -(Self.streakLookbackDays - 1),
                to: Calendar.current.startOfDay(for: Date())
            ) ?? Date()
            let sessions = try await chatHistoryRepository.loadSessions(userId: userId, since: since)
            streakDays = Self.consecutiveStreakDays(from: sessions.map(\.savedAt))
            lastSummaryDate = sessions.map(\.savedAt).max()
        } catch {
            streakDays = 0
        }
    }

    /// 依統整日曆日計算連續天數（今天或昨天有活動才延續）。
    static func consecutiveStreakDays(
        from dates: [Date],
        calendar: Calendar = .current,
        now: Date = Date()
    ) -> Int {
        let daySet = Set(dates.map { calendar.startOfDay(for: $0) })
        guard !daySet.isEmpty else { return 0 }

        var cursor = calendar.startOfDay(for: now)
        if !daySet.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  daySet.contains(yesterday) else {
                return 0
            }
            cursor = yesterday
        }

        var streak = 0
        while daySet.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }
}
