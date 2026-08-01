//
//  ConversationSummarizeResult.swift
//  Come_Talk
//
//  統整分析結果：列點摘要與偵測到的使用者情緒。
//

import Foundation

struct ConversationSummarizeResult: Equatable {
    let summary: String
    let detectedMood: MascotMood
}
