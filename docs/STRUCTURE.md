# Come Talk 目錄結構地圖

App 原始碼根目錄：`Come_Talk/Come_Talk/`  
文件目錄：`Come_Talk/docs/`（專案根，不納入 Xcode target）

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
    UIMod --> SceneMod
    UIMod --> AIMod
    UIMod --> CloudMod
    SceneMod --> CloudMod
    AIMod --> CloudMod
```

## 完整目錄樹

```
Come_Talk/Come_Talk/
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
│   │   └── OAuth-Info.plist
│   ├── Firestore/
│   │   ├── firestore.rules
│   │   ├── firestore.indexes.json
│   │   └── README.md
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
│   │   ├── ViewModels/
│   │   ├── Components/
│   │   └── SignInApple.swift
│   ├── Screens/
│   │   ├── Home/
│   │   ├── History/
│   │   ├── Profile/
│   │   └── Chat/
│   ├── Navigation/
│   └── Shared/
│       ├── Theme/
│       ├── Components/
│       └── Extensions/
│
├── Scene3D/
│   ├── Island/
│   ├── Characters/
│   ├── Appearance/
│   ├── Growth/
│   └── Bridge/
│
├── Assets/
│   └── Assets.xcassets/
│
├── firebase.json
├── .firebaserc
└── Come_Talk.entitlements
```

## 領域對照表

| 想找什麼 | 去哪裡 |
|----------|--------|
| Firestore 規則、部署 | `Cloud/Firestore/` |
| Google / Firebase 設定檔 | `Cloud/Config/` |
| 登入、Firestore CRUD | `Cloud/Auth/`、`Cloud/Repositories/` |
| 使用者 profile 模型 | `Cloud/Models/` |
| 聊天 / 統整 prompt | `AI/Prompts/` |
| Gemini 呼叫 | `AI/Services/` |
| 危機關鍵字偵測 | `AI/Safety/` |
| 登入註冊畫面 | `UI/Auth/` |
| 首頁 2D 外框 | `UI/Screens/Home/` |
| 聊天、歷史、個人頁 | `UI/Screens/Chat|History|Profile/` |
| Tab 導覽 | `UI/Navigation/` |
| 主題色、共用元件 | `UI/Shared/` |
| 3D 島嶼、角色 | `Scene3D/Island/`、`Scene3D/Characters/` |
| 島嶼成長動畫 | `Scene3D/Growth/` |
| SwiftUI ↔ SceneKit 橋接 | `Scene3D/Bridge/` |

## 常用指令

```bash
# 部署 Firestore rules（firebase.json 在 App 根目錄）
cd Come_Talk/Come_Talk
firebase deploy --only firestore:rules

# 編譯
cd Come_Talk
xcodebuild -scheme Come_Talk -destination 'platform=iOS Simulator,name=iPhone 16' build
```
