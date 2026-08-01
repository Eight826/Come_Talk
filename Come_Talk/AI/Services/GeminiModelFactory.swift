//
//  GeminiModelFactory.swift
//  Come_Talk
//
//  共用 Firebase AI Logic 實例與 GenerativeModel 建立。
//

import FirebaseAILogic
import Foundation

enum GeminiModelFactory {
    static func firebaseAI() -> FirebaseAI {
        guard FirebaseBootstrap.isConfigured else {
            fatalError("Firebase must be configured before creating Gemini models.")
        }
        return FirebaseAI.firebaseAI(backend: .googleAI())
    }

    static func counselingModel(
        ai: FirebaseAI,
        modelName: String,
        priorSummaryContext: String?,
        includeCrisisProtocol: Bool
    ) -> GenerativeModel {
        let instruction = CounselingAIConfig.systemInstruction(
            includeCrisisProtocol: includeCrisisProtocol,
            priorSummaryContext: priorSummaryContext
        )
        return ai.generativeModel(
            modelName: modelName,
            generationConfig: CounselingAIConfig.generationConfig,
            systemInstruction: ModelContent(
                role: "system",
                parts: instruction
            )
        )
    }

    static func summarizeModel(ai: FirebaseAI, modelName: String = "gemini-2.5-flash") -> GenerativeModel {
        ai.generativeModel(
            modelName: modelName,
            generationConfig: SummarizeAIConfig.structuredGenerationConfig,
            systemInstruction: ModelContent(
                role: "system",
                parts: SummarizeAIConfig.systemInstructionText
            )
        )
    }
}
