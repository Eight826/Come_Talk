//
//  IslandSceneLayout.swift
//  Come_Talk
//
//  SceneKit 空島 3D 座標與行走邏輯。
//

import SceneKit

enum IslandSceneLayout {
    static let blockUnit: Float = 1.0

    // MARK: - 3D 座標

    static func boundingCenter(for blocks: [VoxelCoord]) -> (x: Int, z: Int) {
        guard !blocks.isEmpty else { return (2, 2) }
        let xs = blocks.map(\.x)
        let zs = blocks.map(\.z)
        return ((xs.min()! + xs.max()!) / 2, (zs.min()! + zs.max()!) / 2)
    }

    static func worldPosition(for block: VoxelCoord, blocks: [VoxelCoord]) -> SCNVector3 {
        worldPosition(for: block, anchoredToCenter: boundingCenter(for: blocks))
    }

    static func worldPosition(
        for block: VoxelCoord,
        anchoredToCenter center: (x: Int, z: Int)
    ) -> SCNVector3 {
        SCNVector3(
            Float(block.x - center.x) * blockUnit,
            Float(block.y) * blockUnit,
            Float(block.z - center.z) * blockUnit
        )
    }

    static func xzExtent(for blocks: [VoxelCoord]) -> (width: Int, depth: Int) {
        guard !blocks.isEmpty else { return (3, 3) }
        let xs = blocks.map(\.x)
        let zs = blocks.map(\.z)
        return (
            (xs.max()! - xs.min()! + 1),
            (zs.max()! - zs.min()! + 1)
        )
    }

    static func surfaceCentroid(for blocks: [VoxelCoord]) -> (x: Float, z: Float) {
        let surface = blocks.filter { $0.y == 1 }
        guard !surface.isEmpty else {
            let center = boundingCenter(for: blocks)
            return (Float(center.x), Float(center.z))
        }
        let sumX = surface.reduce(0) { $0 + $1.x }
        let sumZ = surface.reduce(0) { $0 + $1.z }
        let count = Float(surface.count)
        return (Float(sumX) / count, Float(sumZ) / count)
    }

    static func expansionDirection(
        newBlocks: [VoxelCoord],
        existingBlocks: [VoxelCoord]
    ) -> (x: Float, z: Float) {
        let newCentroid = surfaceCentroid(for: newBlocks)
        let existingCentroid = surfaceCentroid(for: existingBlocks)
        let dx = newCentroid.x - existingCentroid.x
        let dz = newCentroid.z - existingCentroid.z
        let length = sqrt(dx * dx + dz * dz)
        guard length > 0.01 else { return (1, 0) }
        return (dx / length, dz / length)
    }

    static func approachStartPosition(
        for block: VoxelCoord,
        existingBlocks: [VoxelCoord],
        direction: (x: Float, z: Float),
        offsetUnits: Float = 3.5
    ) -> SCNVector3 {
        let attach = worldPosition(for: block, blocks: existingBlocks)
        return SCNVector3(
            attach.x + direction.x * offsetUnits * blockUnit,
            attach.y,
            attach.z + direction.z * offsetUnits * blockUnit
        )
    }

    static func recenterOffset(
        from oldCenter: (x: Int, z: Int),
        to newCenter: (x: Int, z: Int)
    ) -> SCNVector3 {
        SCNVector3(
            Float(oldCenter.x - newCenter.x) * blockUnit,
            0,
            Float(oldCenter.z - newCenter.z) * blockUnit
        )
    }

    static func contentScale(
        for blocks: [VoxelCoord],
        includeApproachMargin: Bool = false
    ) -> Float {
        let extent = xzExtent(for: blocks)
        let maxExtent = Float(max(extent.width, extent.depth, 3))
        // 目標可視寬度愈大，島嶼在畫面中愈大；小島允許略放大。
        var scale = min(1.05, 6.2 / maxExtent)
        if includeApproachMargin {
            scale *= 0.75
        }
        return scale
    }

    static func mascotStandPosition(for block: VoxelCoord, blocks: [VoxelCoord]) -> SCNVector3 {
        let base = worldPosition(for: block, blocks: blocks)
        return SCNVector3(base.x, base.y + blockUnit, base.z)
    }

    // MARK: - 行走

    static func surfaceBlocks(from blocks: [VoxelCoord]) -> Set<VoxelCoord> {
        Set(blocks.filter { $0.y == 1 })
    }

    /// 表面格扣除裝飾佔用格（樹／長椅／路燈等不可走；path 可走）
    static func walkableBlocks(
        from blocks: [VoxelCoord],
        placements: [IslandDecorationPlacement]
    ) -> Set<VoxelCoord> {
        surfaceBlocks(from: blocks)
            .subtracting(IslandDecorLayout.blockedCoords(from: placements))
    }

    static func walkableNeighbors(of block: VoxelCoord, in walkable: Set<VoxelCoord>) -> [VoxelCoord] {
        let candidates = [
            VoxelCoord(x: block.x + 1, y: block.y, z: block.z),
            VoxelCoord(x: block.x - 1, y: block.y, z: block.z),
            VoxelCoord(x: block.x, y: block.y, z: block.z + 1),
            VoxelCoord(x: block.x, y: block.y, z: block.z - 1),
        ]
        return candidates.filter { walkable.contains($0) }
    }

    static func preferredStartBlock(in walkable: Set<VoxelCoord>) -> VoxelCoord? {
        let preferred = IslandLayoutBuilder.homeBlock
        if walkable.contains(preferred) { return preferred }
        let center = IslandLayoutBuilder.islandCenter
        return walkable.min {
            let lScore = abs($0.x - center.x) + abs($0.z - center.z)
            let rScore = abs($1.x - center.x) + abs($1.z - center.z)
            if lScore != rScore { return lScore < rScore }
            if $0.x != $1.x { return $0.x < $1.x }
            return $0.z < $1.z
        }
    }
}
