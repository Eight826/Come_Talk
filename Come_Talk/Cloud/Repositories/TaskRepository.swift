//
//  TaskRepository.swift
//  Come_Talk
//
//  任務：task_definitions（全域，管理員維護）+ users/{uid}/task_progress（個人進度）。
//  - 即時：snapshot listener 讀定義與進度
//  - 進度更新、領取獎勵：runTransaction（讀後寫，避免重複領取）
//

import FirebaseFirestore
import Foundation

enum TaskClaimError: LocalizedError {
    case notActive
    case notCompleted
    case alreadyClaimed
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .notActive: "這個任務目前已停用。"
        case .notCompleted: "任務尚未完成，還不能領取。"
        case .alreadyClaimed: "這個任務的獎勵已經領過了。"
        case let .unknown(message): message
        }
    }
}

/// Transaction block 內使用的錯誤碼（block 在背景執行緒，需 nonisolated）。
nonisolated enum TaskTransactionFailure: Int {
    case notActive = 1
    case notCompleted = 2
    case alreadyClaimed = 3

    static let domain = "ComeTalk.TaskTransaction"
    /// 與 TaskDefinition.maxRewardXP、Firestore rules 一致
    static let maxRewardXP = 100

    var error: NSError {
        NSError(domain: Self.domain, code: rawValue)
    }
}

struct TaskRepository {
    // MARK: - 即時讀取

    /// 啟用中的任務定義，依 order 排序（需複合索引 isActive ASC / order ASC）。
    func observeActiveDefinitions(
        onChange: @escaping ([TaskDefinition]) -> Void,
        onError: @escaping (Error) -> Void
    ) -> FirestoreListenerToken {
        let registration = FirestorePaths.taskDefinitions
            .whereField("isActive", isEqualTo: true)
            .order(by: "order")
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error)
                    return
                }
                guard let snapshot else { return }
                onChange(snapshot.documents.compactMap { TaskDefinition(document: $0) })
            }
        return FirestoreListenerToken(registration)
    }

    /// 自己今天（daily）與里程碑（milestone）的進度。
    func observeProgress(
        userId: String,
        dateKeys: [String],
        onChange: @escaping ([TaskProgress]) -> Void,
        onError: @escaping (Error) -> Void
    ) -> FirestoreListenerToken {
        let registration = FirestorePaths.taskProgress(userId)
            .whereField("dateKey", in: dateKeys)
            .addSnapshotListener { snapshot, error in
                if let error {
                    onError(error)
                    return
                }
                guard let snapshot else { return }
                onChange(snapshot.documents.compactMap { TaskProgress(document: $0) })
            }
        return FirestoreListenerToken(registration)
    }

    // MARK: - 進度更新

    /// 統整完成後呼叫：更新 metric = summary（+1）與 metric = sessions（= 累積次數）的任務。
    func recordSummaryCompleted(userId: String, sessionCount: Int) async {
        await record(userId: userId, metrics: [.summary: nil, .sessions: sessionCount])
    }

    /// 心情打卡後呼叫：更新 metric = checkin 的任務。
    func recordCheckin(userId: String) async {
        await record(userId: userId, metrics: [.checkin: nil])
    }

    /// - Parameter metrics: value 為 nil 代表 +1；非 nil 代表直接設為該值（取 min(goal)）。
    private func record(userId: String, metrics: [TaskMetric: Int?]) async {
        let definitions: [TaskDefinition]
        do {
            let snapshot = try await FirestorePaths.taskDefinitions
                .whereField("isActive", isEqualTo: true)
                .getDocuments()
            definitions = snapshot.documents.compactMap { TaskDefinition(document: $0) }
        } catch {
            return
        }

        let today = TaskDateKey.today()
        for definition in definitions {
            guard let absoluteValue = metrics[definition.metric] else { continue }
            let progressRef = FirestorePaths.taskProgress(userId)
                .document(definition.progressDocumentId(today: today))
            let block = Self.progressBlock(
                progressRef: progressRef,
                taskId: definition.id,
                dateKey: definition.dateKey(today: today),
                goal: definition.goal,
                absoluteValue: absoluteValue
            )
            // 單一任務進度失敗不影響其他任務；下次事件會再補上
            _ = try? await FirestorePaths.db.runTransaction(block)
        }
    }

    // MARK: - 領取獎勵

    /// 以 transaction 讀 task_progress 與 island/state：只有 completed && !claimed 才發 XP 並設 claimed = true。
    /// - Returns: 實際發放的 XP
    func claim(userId: String, definition: TaskDefinition) async throws -> Int {
        let block = Self.claimBlock(
            definitionRef: FirestorePaths.taskDefinitions.document(definition.id),
            progressRef: FirestorePaths.taskProgress(userId).document(definition.progressDocumentId()),
            stateRef: FirestorePaths.islandState(userId)
        )
        do {
            let result = try await FirestorePaths.db.runTransaction(block)
            return (result as? NSNumber)?.intValue ?? 0
        } catch let error as NSError where error.domain == TaskTransactionFailure.domain {
            switch TaskTransactionFailure(rawValue: error.code) {
            case .notActive: throw TaskClaimError.notActive
            case .notCompleted: throw TaskClaimError.notCompleted
            case .alreadyClaimed: throw TaskClaimError.alreadyClaimed
            case nil: throw TaskClaimError.unknown(error.localizedDescription)
            }
        }
    }

    // MARK: - Transaction blocks（在 Firestore 背景佇列執行，不可綁 MainActor）

    nonisolated private static func progressBlock(
        progressRef: DocumentReference,
        taskId: String,
        dateKey: String,
        goal: Int,
        absoluteValue: Int?
    ) -> (Transaction, NSErrorPointer) -> sending Any? {
        { transaction, errorPointer in
            do {
                let snapshot = try transaction.getDocument(progressRef)
                let data = snapshot.data() ?? [:]
                let claimed = data["claimed"] as? Bool ?? false
                guard !claimed else { return nil }

                let old = firestoreInt(data["progress"]) ?? 0
                let newValue = min(goal, absoluteValue ?? (old + 1))
                if snapshot.exists, newValue <= old { return nil }

                transaction.setData(
                    [
                        "taskId": taskId,
                        "dateKey": dateKey,
                        "progress": newValue,
                        "completed": newValue >= goal,
                        "claimed": false,
                        "updatedAt": FieldValue.serverTimestamp(),
                    ],
                    forDocument: progressRef,
                    merge: true
                )
                return nil
            } catch let error as NSError {
                errorPointer?.pointee = error
                return nil
            }
        }
    }

    nonisolated private static func claimBlock(
        definitionRef: DocumentReference,
        progressRef: DocumentReference,
        stateRef: DocumentReference
    ) -> (Transaction, NSErrorPointer) -> sending Any? {
        { transaction, errorPointer in
            do {
                let definitionSnapshot = try transaction.getDocument(definitionRef)
                let progressSnapshot = try transaction.getDocument(progressRef)
                let stateSnapshot = try transaction.getDocument(stateRef)

                guard let definition = definitionSnapshot.data(),
                      definition["isActive"] as? Bool == true else {
                    errorPointer?.pointee = TaskTransactionFailure.notActive.error
                    return nil
                }
                guard let progress = progressSnapshot.data(),
                      progress["completed"] as? Bool == true else {
                    errorPointer?.pointee = TaskTransactionFailure.notCompleted.error
                    return nil
                }
                guard (progress["claimed"] as? Bool ?? false) == false else {
                    errorPointer?.pointee = TaskTransactionFailure.alreadyClaimed.error
                    return nil
                }

                let reward = min(
                    max(firestoreInt(definition["rewardXP"]) ?? 0, 0),
                    TaskTransactionFailure.maxRewardXP
                )

                transaction.updateData(
                    ["claimed": true, "claimedAt": FieldValue.serverTimestamp()],
                    forDocument: progressRef
                )

                if stateSnapshot.exists {
                    let currentXP = firestoreInt(stateSnapshot.data()?["xp"]) ?? 0
                    transaction.updateData(
                        ["xp": currentXP + reward, "updatedAt": FieldValue.serverTimestamp()],
                        forDocument: stateRef
                    )
                } else {
                    transaction.setData(
                        [
                            "xp": reward,
                            "sessionCount": 0,
                            "stage": "egg",
                            "mood": "normal",
                            "updatedAt": FieldValue.serverTimestamp(),
                        ],
                        forDocument: stateRef
                    )
                }
                return NSNumber(value: reward)
            } catch let error as NSError {
                errorPointer?.pointee = error
                return nil
            }
        }
    }
}
