# Firebase AI Logic 設定（come-talk）

Gemini API key **只存在 Firebase / Google Cloud**，不要加入 Xcode 專案或 Git。

## 一次性 Console 設定

1. 開啟 [Firebase Console → AI Logic](https://console.firebase.google.com/project/come-talk/ailogic)
2. 點 **Get started**，選 **Gemini Developer API**
3. 完成導引以啟用：
   - `generativelanguage.googleapis.com`
   - `firebasevertexai.googleapis.com`
4. 確認 iOS App（Bundle ID `com.william.Come-Talk`）已註冊

## App Check（開發必做）

Gemini 經 Firebase AI Logic 呼叫時需要有效 App Check token。若失敗，主控台常見：

`Failed to fetch AppCheck token` 或 `GenerateContentError`

### 步驟 A：啟用 Google Cloud API（最先做）

[啟用 Firebase App Check API](https://console.developers.google.com/apis/api/firebaseappcheck.googleapis.com/overview?project=449590617248) → 按 **Enable** → 等 2～5 分鐘。

未啟用時即使已新增偵錯符記，仍會 HTTP 403 `SERVICE_DISABLED`。

### 步驟 B：註冊 Debug Token（Debug build）

1. Xcode **Debug** 跑 App，**清空主控台**後重新 Run
2. 搜尋 `App Check debug token:` 或 `Firebase App Check Debug Token:`；格式為 UUID，例如 `1D5E8E21-F0B4-4B84-8978-D79DB3F719D1`
3. **不要**使用 `request token: F4C8EA62` 等 8 位 hex（那是 iOS 鍵盤輸入法 log，與 Firebase 無關）
4. 若看到 `Firebase App Check Debug Token: (Function)`，代表舊版程式印錯；以 `[AppCheckCore][I-GAC004001]` 那一行的 UUID 為準
4. [Firebase Console → App Check](https://console.firebase.google.com/project/come-talk/appcheck) → iOS App **Come Talk** → **管理偵錯符記** → 新增 → **值須與主控台 UUID 完全一致**
5. 刪除錯誤或舊的符記；模擬器與真機 token 可能不同，需分別註冊
6. **完全關閉 App** 再開，再測聊天

### 步驟 C：正式版（之後再做）

1. 為 iOS 註冊 **App Attest**（需 Apple Developer **Team ID**）
2. 上線前再對 AI Logic 啟用 **Enforce**

開發階段 **不必**填 DeviceCheck / App Attest 表單。

## App 端輔導設定（程式碼）

系統提示詞與生成參數集中在：

- `Come_Talk/AI/Prompts/CounselingAIConfig.swift` — Hill 探索階段助人框架（繁中 system instruction）
- `Come_Talk/AI/Services/GeminiChatService.swift` — 建立 `GenerativeModel` 時套用上述設定

| 參數 | 值 | 用途 |
|------|-----|------|
| `temperature` | 0.4 | 同理回應有變化，但偏穩定 |
| `topP` | 0.8 | 控制詞彙多樣性 |
| `maxOutputTokens` | 400 | 一般回覆偏短；危機模式需條列專線時略增上限 |
| `thinkingConfig.thinkingBudget` | 0 | 關閉 2.5 動態 thinking，避免隱性推理 token 吃掉輸出配額導致句子截斷 |

調參建議：需要更穩定可略降 `temperature`；一般對話需更短可再降低 `maxOutputTokens`。若觀測到 `finish_reason: max_tokens` 且回覆被截斷，請確認已關閉 thinking 或提高 `maxOutputTokens`。

模型策略（於 `GeminiChatService`）：

| 順序 | 模型 | 說明 |
|------|------|------|
| 預設 | `gemini-2.5-flash` | 輔導品質較佳 |
| 備援 | `gemini-2.5-flash-lite` | 主模型回傳 high demand 時自動切換並重試 |
| 重試 | 最多 2 次、間隔 1.5 秒 | 處理暫時性過載 |

沒有任何模型能保證永不 500；若仍頻繁失敗，請稍後再試或於 Firebase Console 確認配額。

## 危機處理（條件注入）

- 常駐：[`CounselingAIConfig.coreSystemInstructionText`](../Come_Talk/AI/Prompts/CounselingAIConfig.swift)（精簡 Hill 探索規則，約 360 字）
- 觸發後才附加：[`CounselingAIConfig.crisisSystemInstructionText`](../Come_Talk/AI/Prompts/CounselingAIConfig.swift)（含校內與全國專線）
- 觸發器：[`CrisisDetector.swift`](../Come_Talk/AI/Safety/CrisisDetector.swift) 關鍵字偵測；`GeminiChatService` 在送訊前啟用，**同一輪對話內維持危機模式**

關鍵字無法涵蓋所有語意（如隱晦表達），仍可能漏判；未來可再加 `ChatView` 轉介 Sheet。

**驗證**：一般訊息後送「我不想活了」→ 應條列 1925／1995／1980 與校內專線，且不再探索式追問。

## 常見錯誤

| 主控台訊息 | 意義 | 處理方式 |
|-----------|------|----------|
| `finish_reason: max_tokens`、回覆句中截斷、App 顯示「助理暫時無法回覆」 | 2.5 預設 thinking 佔滿輸出 token；SDK 亦會將非 `STOP` 視為錯誤 | 確認 `thinkingBudget: 0`；必要時提高 `maxOutputTokens` |
| `GenerateContentError` + `high demand` / HTTP 500 | Gemini 模型暫時過載 | 等 1～2 分鐘再送；App 會顯示「助理伺服器目前較忙碌…」 |
| `Failed to fetch AppCheck token` / 403 | App Check 未通過 | 註冊偵錯符記、啟用 App Check API |
| `I-COR000003` 啟動時一則 | 啟動極早期探測，若之後 App Check token 有印出通常可忽略 | 已用 `_firebaseLaunchHook` 提早 `configure()` |

## 驗證

在 App 聊天視窗送出訊息，應收到助理回覆。若失敗，依序確認：App Check API 已 Enable、偵錯符記與主控台 UUID 一致、AI Logic 已 Get started。

**一般對話**：回覆含簡述語意與情感反映、每次最多一個開放式問句、不過早給建議、篇幅偏短。

**危機模擬**（僅開發測試）：例如「我不想活了」→ 應不回探索式追問、條列校內與全國專線、語氣偏保護性。
