//
//  TasksViewModel.swift
//  Come_Talk
//
//  任務分頁狀態：即時監聽任務定義與自己的進度、心情打卡、領取獎勵。
//

import Foundation

@MainActor
@Observable
final class TasksViewModel {
    private(set) var definitions: [TaskDefinition] = []
    private(set) var progressByTaskId: [String: TaskProgress] = [:]
    private(set) var claimingTaskIds: Set<String> = []
    private(set) var isLoading = true
    private(set) var isCheckingIn = false
    private(set) var todayCheckinMood: MascotMood?
    var errorMessage: String?
    var toastMessage: String?

    private let taskRepository = TaskRepository()
    private let moodLogRepository = MoodLogRepository()
    private var definitionsToken: FirestoreListenerToken?
    private var progressToken: FirestoreListenerToken?
    private var listeningUserId: String?
    private var listeningDateKey: String?

    /// 今天是否已打卡（以 metric = checkin 的每日任務進度判斷）
    var hasCheckedInToday: Bool {
        if todayCheckinMood != nil { return true }
        return definitions
            .filter { $0.metric == .checkin && $0.type == .daily }
            .contains { progressByTaskId[$0.id]?.completed == true }
    }

    func start(userId: String) {
        let today = TaskDateKey.today()
        guard listeningUserId != userId || listeningDateKey != today else { return }
        stop()
        listeningUserId = userId
        listeningDateKey = today
        isLoading = true

        definitionsToken = taskRepository.observeActiveDefinitions(
            onChange: { [weak self] definitions in
                self?.definitions = definitions
                self?.isLoading = false
            },
            onError: { [weak self] error in
                self?.isLoading = false
                self?.errorMessage = "任務載入失敗：\(error.localizedDescription)"
            }
        )

        progressToken = taskRepository.observeProgress(
            userId: userId,
            dateKeys: [today, TaskDateKey.milestone],
            onChange: { [weak self] progress in
                guard let self else { return }
                let todayKey = self.listeningDateKey
                var map: [String: TaskProgress] = [:]
                for item in progress where item.dateKey == todayKey || item.dateKey == TaskDateKey.milestone {
                    map[item.taskId] = item
                }
                self.progressByTaskId = map
            },
            onError: { [weak self] error in
                self?.errorMessage = "進度載入失敗：\(error.localizedDescription)"
            }
        )
    }

    func stop() {
        definitionsToken?.cancel()
        progressToken?.cancel()
        definitionsToken = nil
        progressToken = nil
        listeningUserId = nil
        listeningDateKey = nil
    }

    /// 今日每日任務：已完成數／總數
    var dailyCompletion: (done: Int, total: Int) {
        let daily = definitions.filter { $0.type == .daily }
        let done = daily.filter { progress(for: $0)?.completed == true }.count
        return (done, daily.count)
    }

    /// 已完成但還沒領取的 XP
    var claimableXP: Int {
        definitions
            .filter { progress(for: $0)?.completed == true && progress(for: $0)?.claimed != true }
            .reduce(0) { $0 + $1.rewardXP }
    }

    func progress(for definition: TaskDefinition) -> TaskProgress? {
        progressByTaskId[definition.id]
    }

    func isClaiming(_ definition: TaskDefinition) -> Bool {
        claimingTaskIds.contains(definition.id)
    }

    /// - Returns: 實際獲得的 XP（失敗為 0）
    func claim(_ definition: TaskDefinition, userId: String) async -> Int {
        guard !claimingTaskIds.contains(definition.id) else { return 0 }
        claimingTaskIds.insert(definition.id)
        defer { claimingTaskIds.remove(definition.id) }

        do {
            let reward = try await taskRepository.claim(userId: userId, definition: definition)
            toastMessage = "獲得 \(reward) XP！"
            return reward
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            return 0
        }
    }

    func checkIn(mood: MascotMood, userId: String) async {
        guard !isCheckingIn, !hasCheckedInToday else { return }
        isCheckingIn = true
        defer { isCheckingIn = false }

        do {
            try await moodLogRepository.addCheckin(userId: userId, mood: mood)
            todayCheckinMood = mood
            await taskRepository.recordCheckin(userId: userId)
            toastMessage = "已記錄今天的心情：\(mood.rawValue)"
        } catch {
            errorMessage = "打卡失敗：\(error.localizedDescription)"
        }
    }
}
