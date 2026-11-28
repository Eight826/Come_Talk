//
//  DecorationCatalogItem.swift
//  Come_Talk
//
//  裝飾目錄（decoration_catalog/{kindId}），kindId 對應 IslandDecorationKind 的 5 種。
//

import FirebaseFirestore
import Foundation

struct DecorationCatalogItem: Identifiable, Equatable {
    let kind: IslandDecorationKind
    let name: String
    let unlockLevel: Int
    let isActive: Bool

    var id: String { kind.rawValue }

    init(kind: IslandDecorationKind, name: String, unlockLevel: Int, isActive: Bool) {
        self.kind = kind
        self.name = name
        self.unlockLevel = unlockLevel
        self.isActive = isActive
    }

    init?(document: DocumentSnapshot) {
        guard let kind = IslandDecorationKind(rawValue: document.documentID),
              let data = document.data() else {
            return nil
        }
        self.kind = kind
        name = data["name"] as? String ?? kind.rawValue
        unlockLevel = max(firestoreInt(data["unlockLevel"]) ?? 1, 1)
        isActive = data["isActive"] as? Bool ?? false
    }
}

/// 依目錄判斷某種裝飾是否可用；目錄未載入時一律允許（維持原本的解鎖規則）。
struct DecorationCatalog: Equatable {
    var items: [IslandDecorationKind: DecorationCatalogItem] = [:]

    func isAvailable(_ kind: IslandDecorationKind, level: Int) -> Bool {
        guard let item = items[kind] else { return true }
        return item.isActive && level >= item.unlockLevel
    }
}
