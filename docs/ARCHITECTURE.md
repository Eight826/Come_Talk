# Come Talk 架構說明

本 App 採 **領域資料夾 + MVVM**：按 Cloud、AI、UI、Scene3D 等領域組織，各畫面仍遵循 View / ViewModel 分層。  
共用狀態使用 Swift Observation（`@Observable` + `.environment` / `@Environment`），**不是**經典 `@EnvironmentObject`。

詳細目錄樹與逐檔對照見 [STRUCTURE.md](STRUCTURE.md)。

## 目錄結構（摘要）

```
Come_Talk/Come_Talk/
├── App/                 啟動、Session、全域主題、注入全域狀態
├── Cloud/               Firebase、Firestore、Repositories、雲端 Models
├── AI/                  Prompt、Gemini 服務、危機偵測、統整結果模型
├── UI/                  SwiftUI（Auth、Screens、Navigation、Shared）
├── Scene3D/             SceneKit 3D（島嶼、角色、成長、裝飾）
├── Assets/              圖片資源
└── Come_Talk.entitlements
```

## 各層職責

| 層級 | 職責 | 禁止 |
|------|------|------|
| `UI/*/Views` | SwiftUI 排版、綁定 ViewModel | 直接呼叫 Firestore / Firebase Auth |
| `UI/*/ViewModels` | UI 狀態、協調 Service / Repository | import SwiftUI（Preview 除外） |
| `Cloud/Auth` | Firebase Auth 封裝 | 持有 UI 狀態 |
| `Cloud/Repositories` | Firestore CRUD、序列化 | UI 邏輯 |
| `Cloud/Models` | 會寫入 Firestore 的資料結構 | import SwiftUI（理想上） |
| `AI/Services` | Gemini 呼叫 | 持有 UI 狀態 |
| `AI/Prompts` | system instruction 文案 | UI 邏輯 |
| `AI/Models` | AI 輸出結構化結果 | UI 邏輯 |
| `Scene3D/` | 3D 場景、島嶼成長視覺、本機裝飾放置 | View 內直接 Firestore（成長經 Coordinator） |
| `UI/Shared` | 設計 token、可重用元件 | Feature 專用邏輯 |

## 功能模組

| 模組 | 主要入口 | 位置 | 狀態 |
|------|----------|------|------|
| Auth | `AuthContainerView` | `UI/Auth/` | 完成 |
| Profile Gate | `ProfileCompletionView` | `UI/Auth/` | 完成 |
| Home（2D 外框） | `HomeView` | `UI/Screens/Home/` | 完成 |
| Home（3D 島嶼） | `EmotionIslandView` | `Scene3D/Bridge/` | 完成 |
| Tasks | `TasksView` | `UI/Screens/Tasks/` | 占位 |
| Chat | `ChatView` | `UI/Screens/Chat/` | 完成（Tab 分頁） |
| History | `HistoryView` | `UI/Screens/History/` | 完成 |
| Profile | `ProfileView` | `UI/Screens/Profile/` | 完成 |

## App 啟動與導覽

```
Come_TalkApp
  ├─ FirebaseBootstrap.configureIfNeeded()
  ├─ SessionManager / AppearanceManager
  ├─ IslandGrowthCoordinator / IslandDecorationPlacementStore
  └─ RootView
       ├─ 未登入 → AuthContainerView
       ├─ Profile 未完成 → ProfileCompletionView
       └─ 已登入且完整 → MainTabView（五分頁）
            ├─ HomeView（內嵌 Scene3D）
            ├─ TasksView（占位）
            ├─ ChatView（隱藏 TabBar）
            ├─ HistoryView
            └─ ProfileView
```

離開 Chat 分頁時：`IslandGrowthCoordinator.playMergeAnimationIfNeeded()`（衛星島併入主島）。

## 全域狀態（Observation Environment）

於 `Come_TalkApp` 建立並向下注入：

| 物件 | 職責 | 主要消費者 |
|------|------|------------|
| `SessionManager` | Auth 身分（`isAuthenticated` / `userId`） | Root、MainTab、Home、History、Profile |
| `AppearanceManager` | 淺／深／系統主題 | App、Profile |
| `IslandGrowthCoordinator` | 依統整次數成長、併入動畫、mood | Root、MainTab、Home、Chat、EmotionIsland |
| `IslandDecorationPlacementStore` | 裝飾選取與放置（本機 UserDefaults） | Root、Home、EmotionIsland |

畫面級 ViewModel（如 `ChatViewModel`）使用 `@State`，不進全域 environment。

## Firebase 初始化

唯一入口：`FirebaseBootstrap.configureIfNeeded()`，由 `AppDelegate` static hook 與 `Come_TalkApp.init` 確保最早呼叫。實作位於 `Cloud/Bootstrap/`。

App Check：Debug → Debug Provider；Release → App Attest。

## Firestore 資料模型

```
users/{userId}                          ← UserProfile
users/{userId}/messages/{messageId}      ← 揮發對話（ChatMessage）
users/{userId}/chat_history/{sessionId}  ← 統整報告（ChatHistorySession）
```

Rules：僅 `request.auth.uid == userId` 可讀寫。

### 非 Firestore 持久化

| 資料 | 儲存 |
|------|------|
| 外觀模式 | UserDefaults `appAppearanceMode` |
| 聊天 session 活躍旗標 | UserDefaults `chatSessionWasActive` |
| 裝飾物放置 | UserDefaults `island.decorationPlacements.{uid}` |
| 島嶼成長視覺 | 記憶體；由 `chat_history` count 重算 |

## Chat → AI → 島嶼成長流程

```
ChatViewModel.send
  → CrisisDetector（必要時注入危機協議）
  → GeminiChatService（CounselingAIConfig）
  → 並行 persist → ChatMessageRepository

ChatViewModel.summarizeAndFinish
  → GeminiSummarizeService → ConversationSummarizeResult
  → ChatHistoryRepository.saveSummaryReport
  → clear messages
  → IslandGrowthCoordinator（mood + queueExpansion）
  → 回到 Home / 離開 Chat → playMergeAnimationIfNeeded
```

注意：`ChatViewModel.sendRemoteHistoryToGemini` 目前為 `false`，不把 Firestore 歷史／過往統整注入 Gemini。

## 島嶼成長與裝飾

| 機制 | 資料來源 | 說明 |
|------|----------|------|
| 成長等級／XP | `chat_history` 文件數（count 聚合查詢） | `IslandGrowthProgress` 換算 level／XP |
| 衛星併入動畫 | Coordinator 狀態機 | 統整後排隊，離開 Chat 或回 Home 播放 |
| 裝飾解鎖／放置 | 本機 UserDefaults | **不上雲**；依成長進度解鎖庫存 |

## ViewModel → 依賴對照

| ViewModel | 依賴 |
|-----------|------|
| `RootViewModel` | `UserRepository` |
| `AuthViewModel` | `AuthService`, `UserRepository`, `SignInApple` |
| `ProfileCompletionViewModel` | `AuthService`, `UserRepository` |
| `HomeViewModel` | `UserRepository`, `ChatHistoryRepository` |
| `ChatViewModel` | Gemini 服務、Message／History／User Repository |
| `HistoryViewModel` | `ChatHistoryRepository` |
| `ProfileViewModel` | `UserRepository`, `AuthService` |

## 新增功能慣例

1. 新畫面 → `UI/Screens/<Name>/`（Views + ViewModels）
2. Firestore 存取 → `Cloud/Repositories/` 新增；View 不可直接存取
3. AI prompt / 服務 → `AI/Prompts/`、`AI/Services/`、`AI/Models/`
4. 3D 場景元件 → `Scene3D/` 對應子資料夾
5. 跨功能 UI → `UI/Shared/`
6. 導覽註冊 → `UI/Navigation/`（`AppTab` + `MainTabView`）

## 已知分層例外（技術債）

- `ChatViewModel` 直接 import Firebase Auth／Firestore（listener、photoURL）
- `ChatHistorySession` / `ChatSender` 依賴 `AppTheme.assistantName`（Cloud／Chat model → UI theme）
- `AI/Models` 依賴 `MascotMood`（Scene3D Appearance）

## 相關文件

- [目錄結構地圖](STRUCTURE.md)
- [Firebase Auth 與 Firestore](FIREBASE_AUTH_FIRESTORE_SETUP.md)
- [Firebase AI Logic](FIREBASE_AI_SETUP.md)
