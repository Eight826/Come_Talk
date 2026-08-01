# Come Talk 架構說明

本 App 採 **領域資料夾 + MVVM**：按 Cloud、AI、UI、Scene3D 等領域組織，各畫面仍遵循 View / ViewModel 分層。

## 目錄結構

```
Come_Talk/Come_Talk/
├── App/                 啟動、Session、全域主題
├── Cloud/               Firebase、Firestore、Repositories、雲端 Models
├── AI/                    Prompt、Gemini 服務、危機偵測
├── UI/                    SwiftUI 畫面（Auth、Screens、Navigation、Shared）
├── Scene3D/               首頁 SceneKit 3D（島嶼、角色、成長動畫）
├── Assets/                圖片資源
└── Come_Talk.entitlements
```

詳細目錄樹見 [STRUCTURE.md](STRUCTURE.md)。

## 各層職責

| 層級 | 職責 | 禁止 |
|------|------|------|
| `UI/*/Views` | SwiftUI 排版、綁定 ViewModel | 直接呼叫 Firestore / Firebase Auth |
| `UI/*/ViewModels` | UI 狀態、協調 Service / Repository | import SwiftUI（Preview 除外） |
| `Cloud/Auth` | Firebase Auth 封裝 | 持有 UI 狀態 |
| `Cloud/Repositories` | Firestore CRUD、序列化 | UI 邏輯 |
| `Cloud/Models` | 會寫入 Firestore 的資料結構 | import SwiftUI |
| `AI/Services` | Gemini 呼叫 | 持有 UI 狀態 |
| `AI/Prompts` | system instruction 文案 | UI 邏輯 |
| `Scene3D/` | 3D 場景、島嶼成長視覺 | 直接 Firestore（經 Coordinator + Repository） |
| `UI/Shared` | 設計 token、可重用元件 | Feature 專用邏輯 |

## 功能模組

| 模組 | 主要入口 | 位置 |
|------|----------|------|
| Auth | `AuthContainerView` | `UI/Auth/` |
| Home（2D 外框） | `HomeView` | `UI/Screens/Home/` |
| Home（3D 島嶼） | `EmotionIslandView` | `Scene3D/Bridge/` |
| Chat | `ChatView` | `UI/Screens/Chat/` |
| History | `HistoryView` | `UI/Screens/History/` |
| Profile | `ProfileView` | `UI/Screens/Profile/` |

## App 啟動與導覽

```
Come_TalkApp
  └─ RootView (+ RootViewModel)
       ├─ 未登入 → AuthContainerView
       ├─ Profile 未完成 → ProfileCompletionView
       └─ 已登入 → MainTabView
            ├─ HomeView（內嵌 Scene3D）
            ├─ HistoryView
            ├─ ProfileView
            └─ fullScreenCover → ChatView
```

全域狀態：`SessionManager`、`AppearanceManager`、`IslandGrowthCoordinator` 經 `@Environment` 注入。

## Firebase 初始化

唯一入口：`FirebaseBootstrap.configureIfNeeded()`，由 `AppDelegate` 載入時的 static hook 最早呼叫。實作位於 `Cloud/Bootstrap/`。

## 部署 Firestore Rules

```bash
cd Come_Talk/Come_Talk
firebase deploy --only firestore:rules
```

## 新增功能慣例

1. 新畫面 → `UI/Screens/<Name>/`（Views + ViewModels）
2. Firestore 存取 → `Cloud/Repositories/` 新增，View 不可直接存取
3. AI prompt / 服務 → `AI/Prompts/` 或 `AI/Services/`
4. 3D 場景元件 → `Scene3D/` 對應子資料夾
5. 跨功能 UI → `UI/Shared/`
6. 導覽註冊 → `UI/Navigation/`

## 相關文件

- [目錄結構地圖](STRUCTURE.md)
- [Firebase Auth 與 Firestore](FIREBASE_AUTH_FIRESTORE_SETUP.md)
- [Firebase AI Logic](FIREBASE_AI_SETUP.md)
