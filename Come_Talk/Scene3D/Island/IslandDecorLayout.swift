//
//  IslandDecorLayout.swift
//  Come_Talk
//
//  依統整次數解鎖的裝飾物總量（不決定座標；座標由玩家放置）。
//

import Foundation

struct IslandDecorationInventory: Equatable {
    let benchCount: Int
    let lampCount: Int
    let pathCount: Int
    let treeCount: Int

    static let empty = IslandDecorationInventory(
        benchCount: 0,
        lampCount: 0,
        pathCount: 0,
        treeCount: 0
    )
}

enum IslandDecorLayout {
    /// 第 2 次統整起：短 path
    static let pathUnlockSession = 2
    /// 第 3 次統整起：path 再延長一格
    static let pathExtendSession = 3
    /// 第 4 次統整起：大樹
    static let bigTreeUnlockSession = 4

    private static let baseSmallTreeCount = 2
    private static let baseBenchCount = 1
    private static let baseLampCount = 2
    private static let pathSegmentACount = 2
    private static let pathSegmentBCount = 1

    static func pathTileCount(forSessionCount sessionCount: Int) -> Int {
        var count = 0
        if sessionCount >= pathUnlockSession {
            count += pathSegmentACount
        }
        if sessionCount >= pathExtendSession {
            count += pathSegmentBCount
        }
        return count
    }

    static func unlockedSmallTreeCount(forSessionCount sessionCount: Int) -> Int {
        guard sessionCount >= 1 else { return 0 }
        return baseSmallTreeCount
    }

    static func unlockedBigTreeCount(forSessionCount sessionCount: Int) -> Int {
        sessionCount >= bigTreeUnlockSession ? 1 : 0
    }

    /// 已孵化後解鎖的裝飾物總量（尚未扣除已放置）。
    static func unlockedInventory(forSessionCount sessionCount: Int, isHatched: Bool) -> IslandDecorationInventory {
        guard isHatched, sessionCount >= 1 else { return .empty }

        return IslandDecorationInventory(
            benchCount: baseBenchCount,
            lampCount: baseLampCount,
            pathCount: pathTileCount(forSessionCount: sessionCount),
            treeCount: unlockedSmallTreeCount(forSessionCount: sessionCount)
                + unlockedBigTreeCount(forSessionCount: sessionCount)
        )
    }

    /// 剩餘可放置數量 = 解鎖總量 − 已放置。
    static func remainingInventory(
        unlocked: IslandDecorationInventory,
        placements: [IslandDecorationPlacement]
    ) -> IslandDecorationInventory {
        let placedBench = placements.filter { $0.kind == .bench }.count
        let placedLamp = placements.filter { $0.kind == .lamp }.count
        let placedPath = placements.filter { $0.kind == .path }.count
        let placedTree = placements.filter { $0.kind == .smallTree || $0.kind == .bigTree }.count

        return IslandDecorationInventory(
            benchCount: max(0, unlocked.benchCount - placedBench),
            lampCount: max(0, unlocked.lampCount - placedLamp),
            pathCount: max(0, unlocked.pathCount - placedPath),
            treeCount: max(0, unlocked.treeCount - placedTree)
        )
    }

    /// 放置「樹木」時下一個實際 kind（先小樹額度，再大樹）。
    static func nextTreeKindToPlace(
        placements: [IslandDecorationPlacement],
        sessionCount: Int,
        isAllowed: (IslandDecorationKind) -> Bool = { _ in true }
    ) -> IslandDecorationKind? {
        let placedSmall = placements.filter { $0.kind == .smallTree }.count
        let placedBig = placements.filter { $0.kind == .bigTree }.count
        if isAllowed(.smallTree), placedSmall < unlockedSmallTreeCount(forSessionCount: sessionCount) {
            return .smallTree
        }
        if isAllowed(.bigTree), placedBig < unlockedBigTreeCount(forSessionCount: sessionCount) {
            return .bigTree
        }
        return nil
    }

    static func surfaceType(
        for block: VoxelCoord,
        placements: [IslandDecorationPlacement]
    ) -> IslandSurfaceType {
        if placements.contains(where: { $0.coord == block && $0.kind == .path }) {
            return .path
        }
        return .grass
    }

    /// 佔用不可走的裝飾格（path 可走）。
    static func blockedCoords(from placements: [IslandDecorationPlacement]) -> Set<VoxelCoord> {
        Set(
            placements
                .filter { $0.kind != .path }
                .map(\.coord)
        )
    }

    static func occupiedCoords(from placements: [IslandDecorationPlacement]) -> Set<VoxelCoord> {
        Set(placements.map(\.coord))
    }

    /// 可放置的頂層空地（非 home、未被佔用）。
    static func validPlacementCoords(
        blocks: [VoxelCoord],
        placements: [IslandDecorationPlacement]
    ) -> Set<VoxelCoord> {
        let surface = Set(blocks.filter { $0.y == 1 })
        return surface
            .subtracting(occupiedCoords(from: placements))
            .subtracting([IslandLayoutBuilder.homeBlock])
    }
}
