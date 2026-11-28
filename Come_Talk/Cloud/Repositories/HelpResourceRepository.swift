//
//  HelpResourceRepository.swift
//  Come_Talk
//
//  help_resources 讀取（所有人可讀）。失敗或為空時退回 HelpResource.fallback。
//

import FirebaseFirestore
import Foundation

struct HelpResourceRepository {
    /// 啟用中的資源，依 order 排序（排序在 client 端做，免額外複合索引）。
    /// 成功時同步更新 `HelpResourceCache`，供危機協議 prompt 使用。
    func fetchActive() async throws -> [HelpResource] {
        let snapshot = try await FirestorePaths.helpResources
            .whereField("isActive", isEqualTo: true)
            .getDocuments()
        let resources = snapshot.documents
            .compactMap { HelpResource(document: $0) }
            .sorted { $0.order < $1.order }
        HelpResourceCache.update(resources)
        return resources
    }

    /// 讀取失敗或為空時退回寫死內容，永遠有東西可顯示。
    func fetchActiveOrFallback() async -> (resources: [HelpResource], isFallback: Bool) {
        do {
            let resources = try await fetchActive()
            return resources.isEmpty ? (HelpResource.fallback, true) : (resources, false)
        } catch {
            return (HelpResource.fallback, true)
        }
    }
}
