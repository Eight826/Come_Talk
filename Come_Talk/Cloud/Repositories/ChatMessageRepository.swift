//
//  ChatMessageRepository.swift
//  Come_Talk
//

import FirebaseFirestore
import Foundation

struct ChatMessageRepository {
    private let db = Firestore.firestore()
    private let messageLimit = 200
    private let batchDeleteLimit = 500

    private func messagesCollection(userId: String) -> CollectionReference {
        db.collection("users").document(userId).collection("messages")
    }

    func loadMessages(userId: String) async throws -> [ChatMessage] {
        let snapshot = try await messagesCollection(userId: userId)
            .order(by: "createdAt", descending: false)
            .limit(to: messageLimit)
            .getDocuments()

        return snapshot.documents.compactMap { ChatMessage(document: $0) }
    }

    func observeMessages(
        userId: String,
        onChange: @escaping @Sendable ([ChatMessage]) -> Void
    ) -> ListenerRegistration {
        messagesCollection(userId: userId)
            .order(by: "createdAt", descending: false)
            .limit(to: messageLimit)
            .addSnapshotListener { snapshot, _ in
                guard let snapshot else { return }
                let messages = snapshot.documents.compactMap { ChatMessage(document: $0) }
                onChange(messages)
            }
    }

    func saveMessage(userId: String, message: ChatMessage) async throws {
        let ref = messagesCollection(userId: userId).document(message.id.uuidString)
        try await ref.setData(message.firestoreData())
    }

    func deleteAllMessages(userId: String) async throws {
        let snapshot = try await messagesCollection(userId: userId).getDocuments()
        guard !snapshot.documents.isEmpty else { return }

        var batch = db.batch()
        var operationCount = 0

        for document in snapshot.documents {
            batch.deleteDocument(document.reference)
            operationCount += 1

            if operationCount >= batchDeleteLimit {
                try await batch.commit()
                batch = db.batch()
                operationCount = 0
            }
        }

        if operationCount > 0 {
            try await batch.commit()
        }
    }
}
