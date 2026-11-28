//
//  HelpResourcesViewModel.swift
//  Come_Talk
//
//  求助資源 Sheet 狀態；讀取 help_resources，失敗時顯示寫死的備援清單。
//

import Foundation

@MainActor
@Observable
final class HelpResourcesViewModel {
    private(set) var resources: [HelpResource] = HelpResourceCache.resources
    private(set) var isLoading = false
    private(set) var isFallback = !HelpResourceCache.isRemote

    private let repository = HelpResourceRepository()

    var campusResources: [HelpResource] { resources.filter { $0.scope == .campus } }
    var nationalResources: [HelpResource] { resources.filter { $0.scope == .national } }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        let result = await repository.fetchActiveOrFallback()
        resources = result.resources
        isFallback = result.isFallback
    }
}
