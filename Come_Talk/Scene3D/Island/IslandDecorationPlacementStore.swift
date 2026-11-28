//
//  IslandDecorationPlacementStore.swift
//  Come_Talk
//
//  玩家放置的裝飾物佈局 — 本機持久化（依 userId）。
//

import Foundation

@MainActor
@Observable
final class IslandDecorationPlacementStore {
    private(set) var placements: [IslandDecorationPlacement] = []
    /// 非 nil 表示放置模式中選取的 bar 種類
    var selectedKind: DecorationThumbnailKind?

    private var userId: String?

    private static let storageKeyPrefix = "island.decorationPlacements."

    func load(userId: String?) {
        self.userId = userId
        selectedKind = nil

        guard let userId else {
            placements = []
            return
        }

        let key = Self.storageKeyPrefix + userId
        guard let data = UserDefaults.standard.data(forKey: key) else {
            placements = []
            return
        }

        do {
            let decoded = try JSONDecoder().decode([IslandDecorationPlacement].self, from: data)
            placements = Self.sanitized(decoded)
        } catch {
            placements = []
        }
    }

    func remainingInventory(unlocked: IslandDecorationInventory) -> IslandDecorationInventory {
        IslandDecorLayout.remainingInventory(unlocked: unlocked, placements: placements)
    }

    func validPlacementCoords(in blocks: [VoxelCoord]) -> Set<VoxelCoord> {
        IslandDecorLayout.validPlacementCoords(blocks: blocks, placements: placements)
    }

    func toggleSelection(_ kind: DecorationThumbnailKind, remainingCount: Int) {
        guard remainingCount > 0 else {
            if selectedKind == kind {
                selectedKind = nil
            }
            return
        }
        selectedKind = selectedKind == kind ? nil : kind
    }

    func clearSelection() {
        selectedKind = nil
    }

    /// 放置模式：在合法格放下選取物。成功回傳實際 kind。
    @discardableResult
    func placeSelected(
        at coord: VoxelCoord,
        blocks: [VoxelCoord],
        unlocked: IslandDecorationInventory,
        sessionCount: Int
    ) -> IslandDecorationKind? {
        guard let selectedKind else { return nil }
        guard validPlacementCoords(in: blocks).contains(coord) else { return nil }

        let remaining = remainingInventory(unlocked: unlocked)
        guard selectedKind.count(in: remaining) > 0 else {
            self.selectedKind = nil
            return nil
        }

        let kind: IslandDecorationKind
        switch selectedKind {
        case .bench:
            kind = .bench
        case .lamp:
            kind = .lamp
        case .path:
            kind = .path
        case .tree:
            guard let treeKind = IslandDecorLayout.nextTreeKindToPlace(
                placements: placements,
                sessionCount: sessionCount
            ) else {
                self.selectedKind = nil
                return nil
            }
            kind = treeKind
        }

        placements.append(IslandDecorationPlacement(coord: coord, kind: kind, rotationSteps: 0))
        persist()

        let after = remainingInventory(unlocked: unlocked)
        if selectedKind.count(in: after) == 0 {
            self.selectedKind = nil
        }
        return kind
    }

    /// 非放置模式：點已放置物／path 收回。成功回傳被收回的 kind。
    @discardableResult
    func pickUp(at coord: VoxelCoord) -> IslandDecorationKind? {
        guard selectedKind == nil else { return nil }
        guard let index = placements.firstIndex(where: { $0.coord == coord }) else { return nil }
        let removed = placements.remove(at: index)
        persist()
        return removed.kind
    }

    /// 非放置模式：將可旋轉裝飾物順時針轉 90°。成功回傳新的 rotationSteps。
    @discardableResult
    func rotateClockwise(at coord: VoxelCoord) -> Int? {
        guard selectedKind == nil else { return nil }
        guard let index = placements.firstIndex(where: { $0.coord == coord }) else { return nil }
        guard placements[index].kind.supportsRotation else { return nil }

        placements[index].rotationSteps = (placements[index].rotationSteps + 1) % 4
        persist()
        return placements[index].rotationSteps
    }

    // MARK: - Private

    private func persist() {
        guard let userId else { return }
        let key = Self.storageKeyPrefix + userId
        do {
            let data = try JSONEncoder().encode(placements)
            UserDefaults.standard.set(data, forKey: key)
        } catch {
            // 本機寫入失敗不阻斷操作；下次 load 可能回退。
        }
    }

    private static func sanitized(_ placements: [IslandDecorationPlacement]) -> [IslandDecorationPlacement] {
        var seen = Set<VoxelCoord>()
        var result: [IslandDecorationPlacement] = []
        for placement in placements {
            if placement.coord == IslandLayoutBuilder.homeBlock { continue }
            if placement.coord.y != 1 { continue }
            if seen.contains(placement.coord) { continue }
            seen.insert(placement.coord)
            result.append(placement)
        }
        return result
    }
}
