//
//  UsageStatsRepository.swift
//  Come_Talk
//
//  daily_stats/{yyyy-MM-dd}：匿名使用統計，給管理後台「總覽」使用。
//  只寫計數器（FieldValue.increment(1)），不寫 uid、內容或任何個資；
//  Security Rules 限制每次只能把 1～3 個計數器各 +1，且只有管理員讀得到。
//  統計失敗不影響 App 功能，所以一律在背景送出、錯誤只記 log。
//

import FirebaseFirestore
import Foundation
import os

enum UsageCounter: String {
    case summaries
    case checkins
    case newUsers
    case activeUsers
    case crisisAlerts
}

struct UsageStatsRepository {
    private static let logger = Logger(subsystem: "Come_Talk", category: "UsageStats")
    private static let activeDayKeyPrefix = "usageStats.lastActiveDay."

    /// 以台北時間切日，和後台顯示一致。
    nonisolated static func dayKey(for date: Date = Date()) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei") ?? .current
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// 計數器 +1；有帶心情時一併累加 mood_<key>。
    func record(_ counter: UsageCounter, mood: MascotMood? = nil) {
        guard FirebaseBootstrap.isConfigured else { return }
        var fields: [String: Any] = [counter.rawValue: FieldValue.increment(Int64(1))]
        if let mood {
            fields["mood_\(mood.schemaKey)"] = FieldValue.increment(Int64(1))
        }
        let ref = Firestore.firestore().collection("daily_stats").document(Self.dayKey())
        Task {
            do {
                try await ref.setData(fields, merge: true)
            } catch {
                Self.logger.debug("usage stats write failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// 每個帳號在這台裝置每天只算一次活躍使用者（日期只存在本機）。
    func recordDailyActiveIfNeeded(userId: String) {
        let defaultsKey = Self.activeDayKeyPrefix + userId
        let today = Self.dayKey()
        guard UserDefaults.standard.string(forKey: defaultsKey) != today else { return }
        UserDefaults.standard.set(today, forKey: defaultsKey)
        record(.activeUsers)
    }
}
