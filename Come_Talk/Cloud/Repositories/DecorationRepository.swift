//
//  DecorationRepository.swift
//  Come_Talk
//
//  users/{uid}/decorations/{id}（取代原本 UserDefaults 本機存放）與 decoration_catalog 讀取。
//  文件 ID 使用座標 `x_y_z`，同一格只會有一個裝飾。
//

import FirebaseFirestore
import Foundation

struct DecorationRepository {
    private func collection(_ userId: String) -> CollectionReference {
        FirestorePaths.decorations(userId)
    }

    static func documentId(for coord: VoxelCoord) -> String {
        "\(coord.x)_\(coord.y)_\(coord.z)"
    }

    func loadPlacements(userId: String) async throws -> [IslandDecorationPlacement] {
        let snapshot = try await collection(userId).getDocuments()
        return snapshot.documents.compactMap(Self.placement(from:))
    }

    func save(userId: String, placement: IslandDecorationPlacement) async throws {
        try await collection(userId)
            .document(Self.documentId(for: placement.coord))
            .setData(Self.firestoreData(placement))
    }

    func delete(userId: String, coord: VoxelCoord) async throws {
        try await collection(userId).document(Self.documentId(for: coord)).delete()
    }

    /// 一次上傳多筆（本機 UserDefaults 遷移用）。
    func saveAll(userId: String, placements: [IslandDecorationPlacement]) async throws {
        guard !placements.isEmpty else { return }
        let batch = FirestorePaths.db.batch()
        for placement in placements.prefix(500) {
            batch.setData(
                Self.firestoreData(placement),
                forDocument: collection(userId).document(Self.documentId(for: placement.coord))
            )
        }
        try await batch.commit()
    }

    /// decoration_catalog 全部 5 種（含停用的，供 isActive 判斷）。
    func loadCatalog() async throws -> DecorationCatalog {
        let snapshot = try await FirestorePaths.decorationCatalog.getDocuments()
        var catalog = DecorationCatalog()
        for document in snapshot.documents {
            if let item = DecorationCatalogItem(document: document) {
                catalog.items[item.kind] = item
            }
        }
        return catalog
    }

    // MARK: - Mapping

    private static func firestoreData(_ placement: IslandDecorationPlacement) -> [String: Any] {
        [
            "kindId": placement.kind.rawValue,
            "x": placement.coord.x,
            "y": placement.coord.y,
            "z": placement.coord.z,
            "rotationSteps": placement.rotationSteps,
            "placedAt": FieldValue.serverTimestamp(),
        ]
    }

    private static func placement(from document: QueryDocumentSnapshot) -> IslandDecorationPlacement? {
        let data = document.data()
        guard let kind = IslandDecorationKind(rawValue: data["kindId"] as? String ?? ""),
              let x = firestoreInt(data["x"]),
              let y = firestoreInt(data["y"]),
              let z = firestoreInt(data["z"]) else {
            return nil
        }
        return IslandDecorationPlacement(
            coord: VoxelCoord(x: x, y: y, z: z),
            kind: kind,
            rotationSteps: firestoreInt(data["rotationSteps"]) ?? 0
        )
    }
}
