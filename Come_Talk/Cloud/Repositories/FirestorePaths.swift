//
//  FirestorePaths.swift
//  Come_Talk
//
//  Firestore 集合／文件路徑集中定義（10 個實體）。
//

import FirebaseFirestore
import Foundation

enum FirestorePaths {
    static var db: Firestore { Firestore.firestore() }

    // MARK: - 全域目錄（管理員維護）

    /// decoration_catalog/{kindId}
    static var decorationCatalog: CollectionReference { db.collection("decoration_catalog") }
    /// task_definitions/{taskId}
    static var taskDefinitions: CollectionReference { db.collection("task_definitions") }
    /// help_resources/{id}
    static var helpResources: CollectionReference { db.collection("help_resources") }

    // MARK: - 使用者私有資料

    /// users/{uid}
    static func user(_ userId: String) -> DocumentReference {
        db.collection("users").document(userId)
    }

    /// users/{uid}/messages
    static func messages(_ userId: String) -> CollectionReference {
        user(userId).collection("messages")
    }

    /// users/{uid}/chat_history
    static func chatHistory(_ userId: String) -> CollectionReference {
        user(userId).collection("chat_history")
    }

    /// users/{uid}/island/state
    static func islandState(_ userId: String) -> DocumentReference {
        user(userId).collection("island").document("state")
    }

    /// users/{uid}/decorations
    static func decorations(_ userId: String) -> CollectionReference {
        user(userId).collection("decorations")
    }

    /// users/{uid}/task_progress
    static func taskProgress(_ userId: String) -> CollectionReference {
        user(userId).collection("task_progress")
    }

    /// users/{uid}/mood_logs
    static func moodLogs(_ userId: String) -> CollectionReference {
        user(userId).collection("mood_logs")
    }
}

/// 包裝 Firestore `ListenerRegistration`，讓 ViewModel 不必 import Firestore。
final class FirestoreListenerToken {
    private var registration: ListenerRegistration?

    init(_ registration: ListenerRegistration) {
        self.registration = registration
    }

    func cancel() {
        registration?.remove()
        registration = nil
    }
}

/// Firestore 數值欄位安全轉 Int（NSNumber / Int64 / Double 皆可）。
nonisolated func firestoreInt(_ value: Any?) -> Int? {
    (value as? NSNumber)?.intValue
}
