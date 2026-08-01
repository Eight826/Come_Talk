# AI（Gemini）設定

Gemini API key **只存在 Firebase / Google Cloud**，不要加入 Xcode 專案或 Git。

## 程式碼位置

| 檔案 | 用途 |
|------|------|
| `AI/Prompts/CounselingAIConfig.swift` | Hill 探索階段助人框架（繁中 system instruction） |
| `AI/Prompts/SummarizeAIConfig.swift` | 統整分析 prompt |
| `AI/Services/GeminiChatService.swift` | 多輪對話 |
| `AI/Services/GeminiSummarizeService.swift` | 統整報告 |
| `AI/Services/GeminiModelFactory.swift` | 建立 GenerativeModel |
| `AI/Safety/CrisisDetector.swift` | 危機關鍵字偵測 |

## App Check（開發必做）

Gemini 經 Firebase AI Logic 呼叫時需要有效 App Check token。Bootstrap 見 `Cloud/Bootstrap/`。

完整設定步驟見 [`docs/FIREBASE_AI_SETUP.md`](../../docs/FIREBASE_AI_SETUP.md)。
