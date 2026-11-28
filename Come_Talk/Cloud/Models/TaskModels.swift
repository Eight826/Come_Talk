//
//  TaskModels.swift
//  Come_Talk
//
//  任務定義（task_definitions/{taskId}）與個人進度（users/{uid}/task_progress/{taskId-yyyy-MM-dd}）。
//

import FirebaseFirestore
import Foundation

enum TaskType: String {
    case daily
    case milestone
}

/// 任務以什麼事件累積進度（擴充欄位，App 依此自動更新進度）。
enum TaskMetric: String {
    /// 完成一次統整 +1
    case summary
    /// 心情打卡 +1
    case checkin
    /// 進度 = 累積統整次數（里程碑用）
    case sessions
}

struct TaskDefinition: Identifiable, Equatable {
    static let maxRewardXP = 100

    let id: String
    let title: String
    let type: TaskType
    let rewardXP: Int
    let isActive: Bool
    let order: Int
    let metric: TaskMetric
    let goal: Int

    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let title = data["title"] as? String,
              let type = TaskType(rawValue: data["type"] as? String ?? "") else {
            return nil
        }
        id = document.documentID
        self.title = title
        self.type = type
        rewardXP = min(max(firestoreInt(data["rewardXP"]) ?? 0, 0), Self.maxRewardXP)
        isActive = data["isActive"] as? Bool ?? false
        order = firestoreInt(data["order"]) ?? 0
        metric = TaskMetric(rawValue: data["metric"] as? String ?? "")
            ?? (type == .milestone ? .sessions : .summary)
        goal = max(firestoreInt(data["goal"]) ?? 1, 1)
    }

    /// 今天（daily）或永久（milestone）的進度文件 key。
    func dateKey(today: String = TaskDateKey.today()) -> String {
        type == .daily ? today : TaskDateKey.milestone
    }

    /// task_progress 文件 ID：`{taskId}-{yyyy-MM-dd}`；里程碑為 `{taskId}-milestone`。
    func progressDocumentId(today: String = TaskDateKey.today()) -> String {
        "\(id)-\(dateKey(today: today))"
    }
}

struct TaskProgress: Identifiable, Equatable {
    let id: String
    let taskId: String
    let dateKey: String
    let progress: Int
    let completed: Bool
    let claimed: Bool
    let claimedAt: Date?

    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let taskId = data["taskId"] as? String else {
            return nil
        }
        id = document.documentID
        self.taskId = taskId
        dateKey = data["dateKey"] as? String ?? ""
        progress = firestoreInt(data["progress"]) ?? 0
        completed = data["completed"] as? Bool ?? false
        claimed = data["claimed"] as? Bool ?? false
        claimedAt = (data["claimedAt"] as? Timestamp)?.dateValue()
    }
}

enum TaskDateKey {
    static let milestone = "milestone"

    static func today(now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: now)
    }
}
