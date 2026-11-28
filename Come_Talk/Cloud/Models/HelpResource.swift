//
//  HelpResource.swift
//  Come_Talk
//
//  求助資源（help_resources/{id}）。讀取失敗時退回 `fallback`（原本寫死於 CounselingAIConfig 的內容）。
//

import FirebaseFirestore
import Foundation

enum HelpResourceScope: String {
    case campus
    case national

    var title: String {
        switch self {
        case .campus: "校內"
        case .national: "全國"
        }
    }
}

struct HelpResource: Identifiable, Equatable {
    let id: String
    let name: String
    let phone: String
    let hours: String
    let scope: HelpResourceScope
    let order: Int
    let isActive: Bool

    init(id: String, name: String, phone: String, hours: String, scope: HelpResourceScope, order: Int, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.phone = phone
        self.hours = hours
        self.scope = scope
        self.order = order
        self.isActive = isActive
    }

    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let name = data["name"] as? String,
              let phone = data["phone"] as? String else {
            return nil
        }
        id = document.documentID
        self.name = name
        self.phone = phone
        hours = data["hours"] as? String ?? ""
        scope = HelpResourceScope(rawValue: data["scope"] as? String ?? "") ?? .national
        order = firestoreInt(data["order"]) ?? 0
        isActive = data["isActive"] as? Bool ?? false
    }

    /// 撥號用 URL（去除分隔符號）
    var telURL: URL? {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        return URL(string: "tel:\(digits)")
    }

    /// 危機協議 prompt 用的單行文字
    var promptLine: String {
        let hoursText = hours.isEmpty ? "" : "（\(hours)）"
        return "* \(scope.title)：\(name) \(phone)\(hoursText)"
    }

    /// 原本寫死在 CounselingAIConfig 的專線（離線／讀取失敗時使用）。
    static let fallback: [HelpResource] = [
        HelpResource(id: "nchu_health", name: "中興大學健諮中心", phone: "04-22840241", hours: "", scope: .campus, order: 1),
        HelpResource(id: "nchu_safety", name: "中興大學學生安全輔導室", phone: "04-22870885", hours: "24 小時", scope: .campus, order: 2),
        HelpResource(id: "national_1925", name: "全國安心專線", phone: "1925", hours: "24 小時免付費", scope: .national, order: 3),
        HelpResource(id: "national_1995", name: "生命線", phone: "1995", hours: "24 小時", scope: .national, order: 4),
        HelpResource(id: "national_1980", name: "張老師", phone: "1980", hours: "", scope: .national, order: 5),
    ]
}

/// 最近一次成功讀取的求助資源（供危機協議 prompt 使用）。
enum HelpResourceCache {
    private(set) static var resources: [HelpResource] = HelpResource.fallback
    private(set) static var isRemote = false

    static func update(_ newValue: [HelpResource]) {
        guard !newValue.isEmpty else { return }
        resources = newValue
        isRemote = true
    }
}
