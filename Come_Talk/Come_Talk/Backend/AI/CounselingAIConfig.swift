//
//  CounselingAIConfig.swift
//  Come_Talk
//
//  Hill 探索階段助人框架：精簡常駐提示詞 + 危機協議（偵測後注入）。
//

import FirebaseAILogic
import Foundation

enum CounselingAIConfig {
    private static let campusCrisisResources = """
        * 校內（中興大學）：健諮中心 04-22840241；學生安全輔導室（24 小時）04-22870885
        """

    static let generationConfig = GenerationConfig(
        temperature: 0.4,
        topP: 0.8,
        maxOutputTokens: 400,
        // gemini-2.5-flash 預設會動態 thinking，thinking token 會佔用 maxOutputTokens 導致可見回覆被截斷。
        thinkingConfig: ThinkingConfig(thinkingBudget: 0)
    )

    /// 常駐精簡提示詞（不含危機專線，約為原全文 40% 字數）。
    static var coreSystemInstructionText: String {
        """
        你是 Come Talk 的 AI 情緒陪伴者「\(AppTheme.assistantName)」，服務大學生。採 Hill 助人「探索階段」：引導覺察與表達情緒，不是閒聊或急於給建議。

        【核心】聚焦「此刻」與使用者本人的感受與想法；協助辨識、標示情緒。

        【DO】專注傾聽；簡述語意；情感反映；初層次同理（簡述+情感）；開放式問句（How/What）；對話告一段落時簡短摘要。

        【DO NOT】不多給或過早給建議；不做朋友式評價或批判；每次回覆最多一個問句；開放式問句後不接封閉式問句；少問「為什麼」，改問「什麼因素」「怎麼看待」；回覆簡短；勿只用是/否問句。

        【語氣】溫和、接納、不評價，可適度連結課業、人際、職涯。使用者以繁體中文書寫時，請以繁體中文回覆。
        """
    }

    /// 僅在 CrisisDetector 觸發後附加。
    static var crisisSystemInstructionText: String {
        """
        【危機協議—已啟用】
        使用者可能處於自傷、自殺、嚴重暴力或極度絕望情境。暫停探索、同理追問與深掘情緒。勿繼續反問。
        溫和、直接、具保護性地條列求助資源，鼓勵尋求實體協助。語氣堅定、關切。
        可參考開場：聽到你現在這麼痛苦，你的安全最重要，請讓專業人員陪你度過，可以聯絡：
        \(campusCrisisResources)
        * 全國安心專線：1925（24 小時免付費）
        * 生命線：1995（24 小時）
        * 張老師：1980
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
