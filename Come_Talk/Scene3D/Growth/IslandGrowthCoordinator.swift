//
//  IslandGrowthCoordinator.swift
//  Come_Talk
//
//  空島成長狀態與併入動畫協調（SceneKit 驅動視覺）。資料來源：users/{uid}/island/state。
//

import Foundation

enum IslandMergePhase: Equatable {
    case idle
    case satelliteApproach
    case merging
    case complete
}

struct PendingIslandMerge: Equatable {
    let previousSessionCount: Int
    let newSessionCount: Int
    let existingBlocks: [VoxelCoord]
    let newBlocks: [VoxelCoord]
}

@MainActor
@Observable
final class IslandGrowthCoordinator {
    private(set) var committedSessionCount = 0
    private(set) var displayBlocks: [VoxelCoord] = IslandLayoutBuilder.baseBlocks
    private(set) var pendingMerge: PendingIslandMerge?
    private(set) var mergePhase: IslandMergePhase = .idle
    private(set) var highlightBlocks: Set<VoxelCoord> = []
    private(set) var isMergeAnimationActive = false
    private(set) var satelliteBlocks: [VoxelCoord] = []
    private(set) var mascotMood: MascotMood = .normal
    /// island/state.xp（統整 +50、任務獎勵另計）；等級 = xp / 100 + 1
    private(set) var xp = 0

    private let chatHistoryRepository = ChatHistoryRepository()
    private let islandStateRepository = IslandStateRepository()
    private var mergeTask: Task<Void, Never>?

    var isHatched: Bool { committedSessionCount >= 1 }

    var growthProgress: IslandGrowthProgress { .from(xp: xp) }
    var level: Int { growthProgress.level }

    var existingBlocksForDisplay: [VoxelCoord] {
        if let pending = pendingMerge, mergePhase == .satelliteApproach {
            return pending.existingBlocks
        }
        return displayBlocks
    }

    /// 目前畫面上島嶼佈景應對應的統整次數（approach 時仍用舊次數）
    var scenerySessionCount: Int {
        guard let pending = pendingMerge else { return committedSessionCount }
        switch mergePhase {
        case .satelliteApproach:
            return pending.previousSessionCount
        case .merging, .complete:
            return pending.newSessionCount
        case .idle:
            return committedSessionCount
        }
    }

    func loadFromHistory(userId: String?) async {
        guard let userId else {
            reset()
            return
        }

        guard FirebaseBootstrap.isConfigured else {
            reset()
            return
        }

        do {
            let state = try await loadOrBootstrapState(userId: userId)
            guard pendingMerge == nil else { return }
            committedSessionCount = state.sessionCount
            xp = state.xp
            mascotMood = state.mood
            displayBlocks = IslandLayoutBuilder.blocks(forSessionCount: state.sessionCount)
            mergePhase = .idle
            highlightBlocks = []
        } catch {
            committedSessionCount = 0
            xp = 0
            displayBlocks = IslandLayoutBuilder.baseBlocks
        }
    }

    /// 讀 island/state；舊帳號沒有此文件時以 chat_history count 聚合建立。
    private func loadOrBootstrapState(userId: String) async throws -> IslandState {
        if let state = try await islandStateRepository.fetch(userId: userId) {
            return state
        }
        let count = try await chatHistoryRepository.historyCount(userId: userId)
        do {
            return try await islandStateRepository.bootstrap(userId: userId, sessionCount: count)
        } catch {
            // 建立失敗（例如離線）仍以舊算法顯示
            return IslandState(
                xp: count * IslandGrowthProgress.xpPerSession,
                sessionCount: count,
                stage: count >= 1 ? .hatched : .egg,
                mood: .normal,
                updatedAt: nil
            )
        }
    }

    /// 統整寫入後：套用心情、XP，並排入衛星島併入動畫。
    func applySummaryResult(_ state: IslandState) {
        mascotMood = state.mood
        xp = max(xp, state.xp)
        queueExpansionAfterSummarize(newSessionCount: state.sessionCount)
    }

    /// 任務領取獎勵後本機同步 XP（伺服器已由 transaction 更新）。
    func applyXPGain(_ amount: Int) {
        guard amount > 0 else { return }
        xp += amount
    }

    func applyDetectedMood(_ mood: MascotMood) {
        mascotMood = mood
    }

    func queueExpansionAfterSummarize(newSessionCount: Int) {
        let previous = committedSessionCount
        let existingBlocks = IslandLayoutBuilder.blocks(forSessionCount: previous)
        let newBlocks = IslandLayoutBuilder.expansionBlocks(from: previous, to: newSessionCount)
        pendingMerge = PendingIslandMerge(
            previousSessionCount: previous,
            newSessionCount: newSessionCount,
            existingBlocks: existingBlocks,
            newBlocks: newBlocks
        )
        satelliteBlocks = newBlocks
    }

    func playMergeAnimationIfNeeded() {
        guard pendingMerge != nil, mergePhase == .idle, !isMergeAnimationActive else { return }

        mergeTask?.cancel()
        mergeTask = Task {
            await performMergeAnimation()
        }
    }

    #if DEBUG
    func debugSimulateExpansion() {
        let newCount = min(committedSessionCount + 1, IslandLayoutBuilder.maxSessionCount)
        queueExpansionAfterSummarize(newSessionCount: newCount)
        playMergeAnimationIfNeeded()
    }
    #endif

    private func reset() {
        mergeTask?.cancel()
        committedSessionCount = 0
        xp = 0
        displayBlocks = IslandLayoutBuilder.baseBlocks
        pendingMerge = nil
        mergePhase = .idle
        highlightBlocks = []
        isMergeAnimationActive = false
        satelliteBlocks = []
        mascotMood = .normal
    }

    private func performMergeAnimation() async {
        guard let pending = pendingMerge else { return }

        isMergeAnimationActive = true
        defer {
            isMergeAnimationActive = false
            mergePhase = .idle
        }

        let newBlocks = pending.newBlocks

        if newBlocks.isEmpty {
            committedSessionCount = pending.newSessionCount
            displayBlocks = IslandLayoutBuilder.blocks(forSessionCount: pending.newSessionCount)
            pendingMerge = nil
            return
        }

        satelliteBlocks = newBlocks
        displayBlocks = pending.existingBlocks

        mergePhase = .satelliteApproach
        try? await Task.sleep(for: .milliseconds(1500))
        guard !Task.isCancelled else { return }

        mergePhase = .merging
        highlightBlocks = Set(newBlocks)
        displayBlocks = IslandLayoutBuilder.blocks(forSessionCount: pending.newSessionCount)
        try? await Task.sleep(for: .milliseconds(800))
        guard !Task.isCancelled else { return }

        committedSessionCount = pending.newSessionCount
        pendingMerge = nil
        mergePhase = .complete
        highlightBlocks = []
        satelliteBlocks = []

        try? await Task.sleep(for: .milliseconds(200))
        guard !Task.isCancelled else { return }
        mergePhase = .idle
    }
}
