//
//  IslandDecorationPlacementStore.swift
//  Come_Talk
//
//  玩家放置的裝飾物佈局 — 存於 users/{uid}/decorations（經 DecorationRepository）。
//  舊版存在 UserDefaults 的佈局會在首次載入時自動上傳並清除。
//

import Foundation

@MainActor
@Observable
final class IslandDecorationPlacementStore {
    private(set) var placements: [IslandDecorationPlacement] = []
    /// 非 nil 表示放置模式中選取的 bar 種類
    var selectedKind: DecorationThumbnailKind?

    /// decoration_catalog：停用或等級不足的種類不給庫存
    private(set) var catalog = DecorationCatalog()
    /// 最近一次雲端同步失敗訊息（不阻斷操作）
    private(set) var syncErrorMessage: String?

    private var userId: String?
    private let repository = DecorationRepository()

    private static let legacyStorageKeyPrefix = "island.decorationPlacements."

    func load(userId: String?) async {
        self.userId = userId
        selectedKind = nil
        syncErrorMessage = nil

        guard let userId, FirebaseBootstrap.isConfigured else {
            placements = []
            return
        }

        if let loadedCatalog = try? await repository.loadCatalog() {
            catalog = loadedCatalog
        }

        do {
            var remote = try await repository.loadPlacements(userId: userId)
            if remote.isEmpty {
                remote = await migrateLegacyPlacements(userId: userId)
            }
            guard self.userId == userId else { return }
            placements = Self.sanitized(remote)
        } catch {
            guard self.userId == userId else { return }
            placements = []
            syncErrorMessage = "裝飾載入失敗，請稍後再試。"
        }
    }

    /// 依統整次數（原規則）與目錄（isActive、unlockLevel）計算解鎖總量。
    func unlockedInventory(sessionCount: Int, isHatched: Bool, level: Int) -> IslandDecorationInventory {
        let base = IslandDecorLayout.unlockedInventory(forSessionCount: sessionCount, isHatched: isHatched)
        let available = { (kind: IslandDecorationKind) in self.catalog.isAvailable(kind, level: level) }
        let smallTrees = available(.smallTree) ? IslandDecorLayout.unlockedSmallTreeCount(forSessionCount: sessionCount) : 0
        let bigTrees = available(.bigTree) ? IslandDecorLayout.unlockedBigTreeCount(forSessionCount: sessionCount) : 0
        return IslandDecorationInventory(
            benchCount: available(.bench) ? base.benchCount : 0,
            lampCount: available(.lamp) ? base.lampCount : 0,
            pathCount: available(.path) ? base.pathCount : 0,
            treeCount: base.treeCount == 0 ? 0 : smallTrees + bigTrees
        )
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
        sessionCount: Int,
        level: Int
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
                sessionCount: sessionCount,
                isAllowed: { catalog.isAvailable($0, level: level) }
            ) else {
                self.selectedKind = nil
                return nil
            }
            kind = treeKind
        }

        let placement = IslandDecorationPlacement(coord: coord, kind: kind, rotationSteps: 0)
        placements.append(placement)
        persistSave(placement)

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
        persistDelete(coord)
        return removed.kind
    }

    /// 非放置模式：將可旋轉裝飾物順時針轉 90°。成功回傳新的 rotationSteps。
    @discardableResult
    func rotateClockwise(at coord: VoxelCoord) -> Int? {
        guard selectedKind == nil else { return nil }
        guard let index = placements.firstIndex(where: { $0.coord == coord }) else { return nil }
        guard placements[index].kind.supportsRotation else { return nil }

        placements[index].rotationSteps = (placements[index].rotationSteps + 1) % 4
        persistSave(placements[index])
        return placements[index].rotationSteps
    }

    // MARK: - Private

    /// 樂觀更新：畫面先變，背景寫 Firestore；失敗只記錄訊息。
    private func persistSave(_ placement: IslandDecorationPlacement) {
        guard let userId else { return }
        Task {
            do {
                try await repository.save(userId: userId, placement: placement)
            } catch {
                syncErrorMessage = "裝飾同步失敗：\(error.localizedDescription)"
            }
        }
    }

    private func persistDelete(_ coord: VoxelCoord) {
        guard let userId else { return }
        Task {
            do {
                try await repository.delete(userId: userId, coord: coord)
            } catch {
                syncErrorMessage = "裝飾同步失敗：\(error.localizedDescription)"
            }
        }
    }

    /// 舊版 UserDefaults 佈局 → 上傳 Firestore → 成功後刪除本機資料。
    private func migrateLegacyPlacements(userId: String) async -> [IslandDecorationPlacement] {
        let key = Self.legacyStorageKeyPrefix + userId
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([IslandDecorationPlacement].self, from: data) else {
            return []
        }
        let legacy = Self.sanitized(decoded)
        do {
            try await repository.saveAll(userId: userId, placements: legacy)
            UserDefaults.standard.removeObject(forKey: key)
        } catch {
            // 上傳失敗保留本機資料，下次再試
        }
        return legacy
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
