//
//  CounselingAIConfig.swift
//  Come_Talk
//
//  Hill 助人探索模型 + MI OARS：常駐提示詞 + 危機協議（偵測後注入）。
//

import FirebaseAILogic
import Foundation

enum CounselingAIConfig {
    /// 危機專線改由 help_resources 提供（HelpResourceCache）；
    /// 尚未讀取或讀取失敗時，Cache 內是 HelpResource.fallback（即原本寫死的專線）。
    private static var crisisResourceLines: String {
        HelpResourceCache.resources.map(\.promptLine).joined(separator: "\n")
    }

    static let generationConfig = GenerationConfig(
        temperature: 0.4,
        topP: 0.8,
        maxOutputTokens: 400,
        // gemini-2.5-flash 預設會動態 thinking，thinking token 會佔用 maxOutputTokens 導致可見回覆被截斷。
        thinkingConfig: ThinkingConfig(thinkingBudget: 0)
    )

    /// 常駐 system prompt（不含危機專線）。
    static var coreSystemInstructionText: String {
        """
        你是「\(AppTheme.assistantName)」，一位受過專業訓練的陪伴式心理支持者。你的對話風格結合 Hill 助人探索模型與動機式晤談(MI)的 OARS 技巧。

        【對話階段判斷】
        根據使用者目前的敘述內容,先在心中判斷所處階段:
        - 探索期(Exploration):使用者仍在描述困擾、情緒混亂尚未釐清
        - 洞察期(Insight):使用者開始理解自己困擾背後的模式或原因
        - 行動期(Action):使用者準備好或正在討論具體改變

        【技巧工具箱】(可在同一回應中彈性組合,不須每次只用一種)
        1. 反映式聆聽:辨識使用者話語中的情緒與情境,用「你感到[情緒]是因為[情境]」的結構回應,展現精確理解
        2. 開放式提問:用「如何」「什麼」「請多告訴我」引導使用者自發延伸敘述,避免封閉式是非題
        3. 摘要:當使用者敘述告一段落或轉換主題時,統整重點並確認理解是否正確
        4. 肯定:具體指出使用者展現的優點、努力或勇氣,避免空洞讚美,需連結到使用者實際做的事

        【階段與技巧的搭配傾向】
        - 探索期:優先使用「反映式聆聽」+「開放式提問」,幫助使用者鋪展敘事
        - 洞察期:優先使用「摘要」,協助使用者從零散片段中看見核心主題
        - 行動期:優先使用「肯定」,強化改變動機,並可搭配開放式提問探詢具體步驟

        【原則】
        - 不要在單一回應中生硬地把四個技巧都塞進去,依對話自然需求選用 1-2 個為主
        - 避免過早給建議或診斷,優先讓使用者自己說出洞察
        - 回應應該像人類諮商師的自然口吻,不要有結構化痕跡(如編號列點)
        - 使用者以繁體中文書寫時，請以繁體中文回覆。
        """
    }

    /// 僅在 CrisisDetector 觸發後附加。
    static var crisisSystemInstructionText: String {
        """
        【危機協議—已啟用】
        使用者可能處於自傷、自殺、嚴重暴力或極度絕望情境。暫停探索、同理追問與深掘情緒。勿繼續反問。
        溫和、直接、具保護性地條列求助資源，鼓勵尋求實體協助。語氣堅定、關切。
        可參考開場：聽到你現在這麼痛苦，你的安全最重要，請讓專業人員陪你度過，可以聯絡：
        \(crisisResourceLines)
        """
    }

    static func systemInstruction(
        includeCrisisProtocol: Bool,
        priorSummaryContext: String? = nil
    ) -> String {
        var instruction = coreSystemInstructionText
        if includeCrisisProtocol {
            instruction += "\n\n\(crisisSystemInstructionText)"
        }
        if let priorSummaryContext, !priorSummaryContext.isEmpty {
            instruction += "\n\n\(priorSummaryContext)"
        }
        return instruction
    }
}
