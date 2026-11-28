//
//  IslandGrowthCoordinator.swift
//  Come_Talk
//
//  空島成長狀態與併入動畫協調（SceneKit 驅動視覺）。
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

    private let chatHistoryRepository = ChatHistoryRepository()
    private var mergeTask: Task<Void, Never>?

    var isHatched: Bool { committedSessionCount >= 1 }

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
            let count = try await chatHistoryRepository.historyCount(userId: userId)
            guard pendingMerge == nil else { return }
            committedSessionCount = count
            displayBlocks = IslandLayoutBuilder.blocks(forSessionCount: count)
            mergePhase = .idle
            highlightBlocks = []
        } catch {
            committedSessionCount = 0
            displayBlocks = IslandLayoutBuilder.baseBlocks
        }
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
