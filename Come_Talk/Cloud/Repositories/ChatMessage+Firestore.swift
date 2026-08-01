//
//  ChatMessage+Firestore.swift
//  Come_Talk
//

import FirebaseFirestore
import Foundation

extension ChatMessage {
    init?(document: DocumentSnapshot) {
        guard let data = document.data(),
              let idString = data["id"] as? String,
              let uuid = UUID(uuidString: idString),
              let text = data["text"] as? String,
              let senderRaw = data["sender"] as? String,
              let sender = ChatSender(rawValue: senderRaw) else {
            return nil
        }

        self.id = uuid
        self.text = text
        self.sender = sender
        self.timestamp = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.quickReplies = data["quickReplies"] as? [String] ?? []
        self.animateAsNew = false
    }

    func firestoreData() -> [String: Any] {
        var data: [String: Any] = [
            "id": id.uuidString,
            "text": text,
            "sender": sender.rawValue,
            "createdAt": Timestamp(date: timestamp),
        ]
        if !quickReplies.isEmpty {
            data["quickReplies"] = quickReplies
        }
        return data
    }
}
