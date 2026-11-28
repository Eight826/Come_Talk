# Come Talk 目錄結構地圖

App 原始碼根目錄：`Come_Talk/Come_Talk/`  
文件目錄：`Come_Talk/docs/`（專案根，不納入 Xcode target）

掃描基準：約 99 個 Swift 檔（2026-08）

## 領域關係

```mermaid
flowchart TB
    subgraph appSource [Come_Talk/Come_Talk]
        AppMod[App]
        CloudMod[Cloud]
        AIMod[AI]
        UIMod[UI]
        SceneMod[Scene3D]
    end

    AppMod --> UIMod
    AppMod --> CloudMod
    AppMod --> SceneMod
    UIMod --> SceneMod
    UIMod --> AIMod
    UIMod --> CloudMod
    SceneMod --> CloudMod
    AIMod --> CloudMod
    AIMod --> SceneMod
```

| 箭頭 | 含義 |
|------|------|
| App → UI / Cloud / Scene3D | 啟動、Bootstrap、注入全域 `@Observable` |
| UI → Cloud | ViewModel 經 AuthService / Repository |
| UI → AI | ChatViewModel 呼叫 Gemini 服務 |
| UI → Scene3D | Home / Auth 嵌入 3D 島與角色 |
| Scene3D → Cloud | 僅 `IslandGrowthCoordinator` 讀 `chat_history` 計數 |
| AI → Cloud | 依賴 Firebase Bootstrap / AI Logic |
| AI → Scene3D | `ConversationSummarizeResult` 使用 `MascotMood` |

## 完整目錄樹

```
Come_Talk/                          ← Xcode / Git 專案根
├── README.md                       ← 環境版本、建置、部署、測試入口
├── Come_Talk.xcodeproj/
├── docs/
│   ├── ARCHITECTURE.md
│   ├── STRUCTURE.md                ← 本文件
│   ├── FIREBASE_AUTH_FIRESTORE_SETUP.md
│   ├── FIREBASE_AI_SETUP.md
│   └── api_doc.md                  ← API 文件（BaaS 資料操作、權限、錯誤碼、REST 範例）
├── firebase/                       ← 後端（BaaS）設定與腳本，不納入 Xcode target
│   ├── firebase.json / .firebaserc
│   ├── firestore.rules             ← Security Rules（本人／管理員 claim／欄位驗證）
│   ├── firestore.indexes.json      ← 複合索引
│   ├── package.json                ← npm scripts（test:rules、seed、set-admin、explain）
│   ├── tests/rules.test.mjs        ← 規則測試（模擬器 + mocha）
│   ├── scripts/                    ← seed.mjs、set-admin.mjs、explain.mjs
│   ├── seed/seed.json              ← 全域目錄種子資料
│   ├── admin/index.html            ← 網頁管理後台
│   └── README.md
├── .agents/                        ← Cursor agent skills（非 App 程式碼）
│
└── Come_Talk/                      ← App 原始碼根
    ├── App/
    │   ├── Come_TalkApp.swift
    │   ├── AppDelegate.swift
    │   ├── SessionManager.swift
    │   ├── AppearanceManager.swift
    │   └── AppAppearanceMode.swift
    │
    ├── Cloud/
    │   ├── Config/
    │   │   ├── GoogleService-Info.plist
    │   │   ├── GoogleService-Info.plist.example
    │   │   └── OAuth-Info.plist
    │   ├── Bootstrap/
    │   │   ├── FirebaseBootstrap.swift
    │   │   └── ComeTalkAppCheckProviderFactory.swift
    │   ├── Auth/
    │   │   └── AuthService.swift
    │   ├── Repositories/
    │   │   ├── UserRepository.swift
    │   │   ├── ChatMessageRepository.swift
    │   │   ├── ChatHistoryRepository.swift
    │   │   └── ChatMessage+Firestore.swift
    │   └── Models/
    │       ├── UserProfile.swift
    │       ├── ChatHistorySession.swift
    │       ├── AuthProvider.swift
    │       ├── GenderOption.swift
    │       └── ReasonForUseOption.swift
    │
    ├── AI/
    │   ├── Models/
    │   │   └── ConversationSummarizeResult.swift
    │   ├── Prompts/
    │   │   ├── CounselingAIConfig.swift
    │   │   └── SummarizeAIConfig.swift
    │   ├── Services/
    │   │   ├── GeminiModelFactory.swift
    │   │   ├── GeminiChatService.swift
    │   │   └── GeminiSummarizeService.swift
    │   ├── Safety/
    │   │   └── CrisisDetector.swift
    │   └── README.md
    │
    ├── UI/
    │   ├── Auth/
    │   │   ├── Views/
    │   │   │   ├── AuthContainerView.swift
    │   │   │   ├── LoginView.swift
    │   │   │   ├── RegisterView.swift
    │   │   │   └── ProfileCompletionView.swift
    │   │   ├── ViewModels/
    │   │   │   ├── AuthViewModel.swift
    │   │   │   └── ProfileCompletionViewModel.swift
    │   │   ├── Components/
    │   │   │   ├── AuthFormField.swift
    │   │   │   ├── AuthMultilineField.swift
    │   │   │   ├── AuthAgePicker.swift
    │   │   │   ├── AuthGenderPicker.swift
    │   │   │   ├── AuthReasonPicker.swift
    │   │   │   ├── AuthSocialButton.swift
    │   │   │   ├── AuthGlassCard.swift
    │   │   │   ├── AuthIslandHeroView.swift
    │   │   │   └── ComeTalkBrandTitle.swift
    │   │   └── SignInApple.swift
    │   ├── Screens/
    │   │   ├── Home/
    │   │   │   ├── HomeView.swift
    │   │   │   ├── HomeViewModel.swift
    │   │   │   ├── HomeBackgroundView.swift
    │   │   │   ├── WeatherOverlayView.swift
    │   │   │   ├── HomeGrowthProgressCard.swift
    │   │   │   ├── HomeDecorationInventoryBar.swift
    │   │   │   ├── DecorationThumbnailSceneView.swift
    │   │   │   └── HomeTestControlPanel.swift
    │   │   ├── Tasks/
    │   │   │   └── TasksView.swift              ← 占位（即將登場）
    │   │   ├── Chat/
    │   │   │   ├── Views/
    │   │   │   │   └── ChatView.swift
    │   │   │   ├── ViewModels/
    │   │   │   │   └── ChatViewModel.swift
    │   │   │   ├── Models/
    │   │   │   │   ├── ChatMessage.swift
    │   │   │   │   └── ChatSender.swift
    │   │   │   └── Components/
    │   │   │       ├── ChatBackgroundView.swift
    │   │   │       ├── ChatTopBarView.swift
    │   │   │       ├── ChatMessageListView.swift
    │   │   │       ├── ChatBubbleView.swift
    │   │   │       ├── ChatInputBarView.swift
    │   │   │       ├── ChatTypingIndicatorView.swift
    │   │   │       ├── ChatRecordingOverlayView.swift
    │   │   │       ├── ChatSummaryReportSheet.swift
    │   │   │       └── CompanionAvatarView.swift
    │   │   ├── History/
    │   │   │   ├── HistoryView.swift
    │   │   │   └── HistoryViewModel.swift
    │   │   └── Profile/
    │   │       ├── ProfileView.swift
    │   │       └── ProfileViewModel.swift
    │   ├── Navigation/
    │   │   ├── RootView.swift
    │   │   ├── RootViewModel.swift
    │   │   ├── MainTabView.swift
    │   │   ├── AppTab.swift
    │   │   └── TabBarView.swift
    │   └── Shared/
    │       ├── Theme/
    │       │   └── AppTheme.swift
    │       ├── Components/
    │       │   └── UserAvatarView.swift
    │       └── Extensions/
    │           └── UIApplication+RootViewController.swift
    │
    ├── Scene3D/
    │   ├── Appearance/
    │   │   ├── HomeEnvironment.swift
    │   │   ├── MascotMood.swift
    │   │   ├── WeatherType.swift
    │   │   └── TimeOfDay.swift
    │   ├── Bridge/
    │   │   └── EmotionIslandView.swift
    │   ├── Growth/
    │   │   ├── IslandGrowthCoordinator.swift
    │   │   └── IslandGrowthProgress.swift
    │   ├── Characters/
    │   │   ├── EggSceneNode.swift
    │   │   ├── MascotSceneNode.swift
    │   │   ├── MascotBodyFactory.swift
    │   │   ├── SceneUSDZLoader.swift
    │   │   └── Models/
    │   │       ├── egg.usdz
    │   │       ├── MascotNormal.usdz
    │   │       ├── MascotHappy.usdz
    │   │       ├── MascotSad.usdz
    │   │       └── MascotAngry.usdz
    │   └── Island/
    │       ├── IslandSceneView.swift
    │       ├── IslandSceneController.swift
    │       ├── IslandSceneLayout.swift
    │       ├── IslandLayoutBuilder.swift
    │       ├── IslandExpansionChunk.swift
    │       ├── VoxelCoord.swift
    │       ├── IslandVoxelNodeFactory.swift
    │       ├── IslandSurfaceType.swift
    │       ├── IslandSceneColors.swift
    │       ├── IslandSceneArt.swift
    │       ├── IslandDecorationKind.swift
    │       ├── IslandDecorLayout.swift
    │       ├── IslandDecorationNodeFactory.swift
    │       └── IslandDecorationPlacementStore.swift
    │
    ├── Assets/
    │   └── Assets.xcassets/
    │       ├── AppIcon.appiconset/
    │       ├── AccentColor.colorset/
    │       ├── MascotNormal.imageset/
    │       ├── MascotHappy.imageset/
    │       ├── MascotSad.imageset/
    │       └── MascotAngry.imageset/
    │
    └── Come_Talk.entitlements
```

## 領域對照表

| 想找什麼 | 去哪裡 |
|----------|--------|
| Firestore 規則、索引、部署、種子與管理腳本 | 專案根 `firebase/` |
| Google / Firebase 設定檔 | `Cloud/Config/` |
| 登入、Firestore CRUD | `Cloud/Auth/`、`Cloud/Repositories/` |
| 使用者 profile 模型 | `Cloud/Models/` |
| 聊天 / 統整 prompt | `AI/Prompts/` |
| Gemini 呼叫 | `AI/Services/` |
| 統整結果模型（含 mood） | `AI/Models/` |
| 危機關鍵字偵測 | `AI/Safety/` |
| 登入註冊畫面 | `UI/Auth/` |
| 首頁 2D 外框、裝飾庫存 UI | `UI/Screens/Home/` |
| 任務分頁 | `UI/Screens/Tasks/` |
| 聊天、歷史、個人頁 | `UI/Screens/Chat\|History\|Profile/` |
| Tab 導覽（五分頁） | `UI/Navigation/` |
| 主題色、共用元件 | `UI/Shared/` |
| 3D 島嶼、voxel、裝飾 | `Scene3D/Island/` |
| 角色 USDZ、蛋／吉祥物 | `Scene3D/Characters/` |
| 天氣／時段／情緒外觀 | `Scene3D/Appearance/` |
| 島嶼成長動畫與 XP | `Scene3D/Growth/` |
| SwiftUI ↔ SceneKit 橋接 | `Scene3D/Bridge/` |

## 常用指令

```bash
# 部署 Firestore rules 與索引（firebase.json 在 firebase/）
cd firebase
npx firebase deploy --only firestore:rules,firestore:indexes

# 規則測試（自動啟動 Firestore 模擬器）
cd firebase && npm install && npm run test:rules

# 編譯
cd Come_Talk
xcodebuild -scheme Come_Talk -destination 'platform=iOS Simulator,name=iPhone 16' build
```
