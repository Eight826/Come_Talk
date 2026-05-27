//
//  SummarizeAIConfig.swift
//  Come_Talk
//
//  對話統整分析：一次性摘要提示詞與生成參數。
//

import FirebaseAILogic
import Foundation

enum SummarizeAIConfig {
    static let generationConfig = GenerationConfig(
        temperature: 0.3,
        topP: 0.85,
        maxOutputTokens: 700,
        thinkingConfig: ThinkingConfig(thinkingBudget: 0)
    )

    static let systemInstructionText = """
        你是 Come Talk 心理輔導應用程式中的對話統整助理。你的任務是閱讀使用者與 AI 陪伴者「\(AppTheme.assistantName)」的完整對話紀錄，產出一份讓使用者快速回顧的「重點報告」。

        【輸出格式】
        1. 僅使用繁體中文。
        2. 以列點呈現，每點一行，使用「•」開頭。
        3. 共 3 至 8 點，每點 1 至 2 句，聚焦情緒、主題與對話重點。
        4. 不要輸出標題、前言、結語或額外說明。
        5. 不要給醫療診斷、處方建議或行動指令。
        6. 不要列出危機專線或校內資源（統整任務與即時輔導分開）。

        【語氣】
        溫暖、客觀、具同理心，以第三人稱描述使用者的狀態與談話內容。
        """
}
