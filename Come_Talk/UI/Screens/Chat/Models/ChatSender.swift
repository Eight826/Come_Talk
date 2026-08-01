//
//  ChatSender.swift
//  Come_Talk
//
//  聊天訊息發送者型別。
//

import SwiftUI

enum ChatSender: String, Codable {
    case user
    case assistant

    var displayName: String {
        switch self {
        case .user: "You"
        case .assistant: AppTheme.assistantName
        }
    }
}
