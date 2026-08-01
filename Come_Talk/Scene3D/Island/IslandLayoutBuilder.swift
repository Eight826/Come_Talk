//
//  IslandLayoutBuilder.swift
//  Come_Talk
//
//  依統整次數產生空島方塊佈局。
//

import Foundation

enum IslandLayoutBuilder {
    static let maxSessionCount = 20

    /// 島嶼視覺中心（放置評分與吉祥物地標用）
    static let islandCenter = VoxelCoord(x: 2, y: 1, z: 2)

    /// 吉祥物預設站立格
    static let homeBlock = VoxelCoord(x: 2, y: 1, z: 2)

    /// 手工編排的不對稱有機空島：頂層平台 + 懸空底層
    ///
    /// 俯視 (y=1)：
    ///     z=0  z=1  z=2  z=3  z=4
    /// x=0              .
    /// x=1         .    .
    /// x=2    .    .    .
    /// x=3    .    .    .
    /// x=4         .    .
    static let baseBlocks: [VoxelCoord] = {
        let surface: [VoxelCoord] = [
            VoxelCoord(x: 2, y: 1, z: 0),
            VoxelCoord(x: 3, y: 1, z: 0),

            VoxelCoord(x: 1, y: 1, z: 1),
            VoxelCoord(x: 2, y: 1, z: 1),
            VoxelCoord(x: 3, y: 1, z: 1),
            VoxelCoord(x: 4, y: 1, z: 1),

            VoxelCoord(x: 0, y: 1, z: 2),
            VoxelCoord(x: 1, y: 1, z: 2),
            VoxelCoord(x: 2, y: 1, z: 2),
            VoxelCoord(x: 3, y: 1, z: 2),
            VoxelCoord(x: 4, y: 1, z: 2),

            VoxelCoord(x: 2, y: 1, z: 3),
            VoxelCoord(x: 3, y: 1, z: 3),
            VoxelCoord(x: 4, y: 1, z: 3),

            VoxelCoord(x: 3, y: 1, z: 4),
        ]

        let cliffTips: Set<VoxelCoord> = [
            VoxelCoord(x: 0, y: 1, z: 2),
            VoxelCoord(x: 3, y: 1, z: 4),
        ]

        var blocks = Set(surface)
        for block in surface where !cliffTips.contains(block) {
            blocks.insert(VoxelCoord(x: block.x, y: 0, z: block.z))
        }
        return sortedBlocks(blocks)
    }()

    /// 依統整次數回傳完整方塊集合。第 1 次統整僅孵化，不擴張方塊。
    static func blocks(forSessionCount sessionCount: Int) -> [VoxelCoord] {
        let cappedCount = min(max(sessionCount, 0), maxSessionCount)
        guard cappedCount > 0 else {
            return baseBlocks
        }

        var result = Set(baseBlocks)
        if cappedCount == 1 {
            return sortedBlocks(result)
        }

        for round in 1 ..< cappedCount {
            let expansion = nextExpansionBlocks(onto: result, seed: round)
            result.formUnion(expansion)
        }
        return sortedBlocks(result)
    }

    /// 兩次統整次數之間新增的方塊（供併入動畫高亮）。
    static func expansionBlocks(from oldCount: Int, to newCount: Int) -> [VoxelCoord] {
        let oldSet = Set(blocks(forSessionCount: oldCount))
        let newSet = Set(blocks(forSessionCount: newCount))
        return sortedBlocks(newSet.subtracting(oldSet))
    }

    // MARK: - Private

    private static func sortedBlocks(_ blocks: some Sequence<VoxelCoord>) -> [VoxelCoord] {
        blocks.sorted {
            if $0.y != $1.y { return $0.y < $1.y }
            if $0.z != $1.z { return $0.z < $1.z }
            return $0.x < $1.x
        }
    }

    private static func nextExpansionBlocks(
        onto existing: Set<VoxelCoord>,
        seed: Int
    ) -> Set<VoxelCoord> {
        IslandExpansionChunk.placement(onto: existing, seed: seed)
    }
}
