# Come Talk

大學生情緒陪伴 iOS App：和 AI 陪伴者「聊天 → 統整報告 → 心情島嶼成長」。
後端採 **Firebase BaaS（NoSQL）**：Firebase Auth、Cloud Firestore、Firebase AI Logic（Gemini）、App Check，沒有自建 API 伺服器。

- 架構與分層：[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- 目錄地圖：[docs/STRUCTURE.md](docs/STRUCTURE.md)
- API 文件（資料操作、權限、錯誤碼、REST 範例）：[docs/api_doc.md](docs/api_doc.md)
- Firebase Auth／Firestore 設定與測試清單：[docs/FIREBASE_AUTH_FIRESTORE_SETUP.md](docs/FIREBASE_AUTH_FIRESTORE_SETUP.md)
- Firebase AI Logic／App Check 設定：[docs/FIREBASE_AI_SETUP.md](docs/FIREBASE_AI_SETUP.md)

## 功能

| 分頁 | 功能 |
|------|------|
| 首頁 | 3D 心情島嶼（SceneKit）、像素風日夜天空與天氣、等級與 XP、連續天數、擺放裝飾 |
| 任務 | 每日任務與成長里程碑（即時同步）、今天心情打卡、領取 XP |
| 聊天 | 與 AI 陪伴者對話、危機偵測、求助資源、統整分析報告 |
| 歷史 | 過往統整報告（分頁載入、依心情篩選） |
| 個人 | 個人資料、外觀模式、重新觀看教學、登出 |
| 全部分頁 | 第一次進入時的教學導覽 |
| 管理後台（網頁） | 匿名使用統計總覽、內容檢查；任務、裝飾、求助資源的新增／編輯／上下架／刪除；操作紀錄與目錄 JSON 匯出（需管理員權限，閒置 30 分鐘自動登出） |

## 環境版本

### iOS App（讀自 `project.pbxproj` 與 `Package.resolved`）

| 項目 | 版本 |
|------|------|
| Xcode | 專案建立於 Xcode 26.3（`LastUpgradeCheck = 2630`）；已驗證可用 **Xcode 27.2** 建置 |
| iOS 最低版本 | **iOS 17.6**（`IPHONEOS_DEPLOYMENT_TARGET`） |
| 支援裝置 | iPhone、iPad（`TARGETED_DEVICE_FAMILY = 1,2`） |
| Swift | **Swift 5** 語言模式（`SWIFT_VERSION = 5.0`） |
| 並行設定 | 預設 actor isolation = `MainActor`；Approachable Concurrency = YES |
| Bundle ID | `com.william.Come-Talk` |

| Swift Package | 需求 | 鎖定版本 |
|---------------|------|----------|
| firebase-ios-sdk（Auth、Firestore、AILogic、AppCheck、Core） | ≥ 12.15.0（up to next major） | **12.18.0** |
| GoogleSignIn-iOS | ≥ 8.0.0 | **8.0.0** |
| SDWebImageSwiftUI | ≥ 3.0.0 | **3.1.4**（SDWebImage 5.21.7） |
| app-check（Firebase 相依） | — | 11.3.2 |

> firebase-ios-sdk 12.14 以前的版本在 Xcode 27 上編譯失敗（FirebaseAI 的 `LanguageModelSession.Error`），所以最低版本設為 12.15.0。

### 後端工具（`firebase/package.json`）

| 項目 | 版本 |
|------|------|
| Node.js | ≥ 20（`firebase@13` 建議 **24.12 以上**） |
| Java（Firestore 模擬器） | **JDK 21 以上** |
| firebase-tools | 15.37.0 |
| firebase-admin | 14.5.1 |
| firebase（JS SDK，規則測試） | 13.4.0 |
| @firebase/rules-unit-testing | 6.0.0 |
| mocha | 12.0.3 |
| 管理後台 Firebase JS SDK（CDN） | 12.6.0 |

## 試用 App（TestFlight）

App 透過 Apple TestFlight 發佈，不需要自己編譯：

1. 在 iPhone 安裝 [TestFlight](https://apps.apple.com/app/testflight/id899247664)
2. 開啟邀請連結：https://testflight.apple.com/join/hBfjDHwT
3. 安裝 Come Talk 後，用一般使用者測試帳號登入：`demo@cometalk.test` / `Demo!123`（管理員帳號見下方「測試入口與帳號」）

> 最新版本為 **1.4（build 4）**，新增 Google／Apple 快速登入，2026-12-15 送交 TestFlight 審核中。審核通過前，連結安裝到的是前一版，請用上面的 Email 測試帳號登入。

下方「快速開始」是給開發者自行編譯用的。

## 快速開始

### 1. 放置 `GoogleService-Info.plist`

此檔含專案金鑰，**不納入 Git**（已在 `.gitignore`）。

1. Firebase Console → 專案設定 → 你的 iOS App（Bundle ID `com.william.Come-Talk`）→ 下載 `GoogleService-Info.plist`
2. 放到 `Come_Talk/Cloud/Config/GoogleService-Info.plist`
   （同目錄有 [`GoogleService-Info.plist.example`](Come_Talk/Cloud/Config/GoogleService-Info.plist.example) 可參考欄位）
3. Xcode 專案使用資料夾同步（file system synchronized group），放進去就會自動加入 target

Google 登入需要的 URL Scheme（`REVERSED_CLIENT_ID`）不用手動設定：建置時 Xcode 的「Register Google URL Scheme」腳本會從 `GoogleService-Info.plist` 讀出來寫進 App 的 Info.plist。沒放這個檔案時 App 仍可建置，只是 Google 登入會顯示「尚未設定完成」。

### 2. 建置 App

```bash
# 列出可用模擬器
xcrun simctl list devices available

# 建置（把 <SIMULATOR_NAME> 換成上一步的名稱，例如 iPhone 17 Pro）
xcodebuild -project Come_Talk.xcodeproj -scheme Come_Talk \
  -destination 'platform=iOS Simulator,name=<SIMULATOR_NAME>' build
```

若 `xcode-select` 指向 Command Line Tools，可在指令前加
`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`，或用 Xcode 開啟 `Come_Talk.xcodeproj` 直接 Run。

Debug build 第一次執行時要在 Firebase Console 註冊 App Check debug token，見 [docs/FIREBASE_AI_SETUP.md](docs/FIREBASE_AI_SETUP.md)。

### 3. Firebase 後端（`firebase/`）

```bash
cd firebase
npm install
npx firebase login
```

部署 Security Rules 與索引：

```bash
cd firebase && npx firebase deploy --only firestore:rules,firestore:indexes
```

匯入種子資料（三個全域目錄 + 示範帳號 + 60 份示範報告；需服務帳戶金鑰，見 [firebase/README.md](firebase/README.md)）：

```bash
cd firebase && DEMO_PASSWORD='<DEMO_PASSWORD>' npm run seed
```

建立管理員帳號並加上權限（帳號不存在會自動建立；該帳號需重新登入才會生效）：

```bash
cd firebase && ADMIN_PASSWORD='<ADMIN_PASSWORD>' npm run set-admin -- admin@cometalk.test
```

> 服務帳戶金鑰請存成 `firebase/serviceAccountKey.json` 或用 `GOOGLE_APPLICATION_CREDENTIALS` 指定；`serviceAccountKey*.json` 已在 `.gitignore`，**切勿 commit**。

## 測試

### Security Rules 測試（Firestore 模擬器 + mocha）

```bash
cd firebase && npm run test:rules
```

會自動啟動模擬器並執行 [`firebase/tests/rules.test.mjs`](firebase/tests/rules.test.mjs)（35 個案例），涵蓋：未登入讀使用者資料被拒、讀別人的報告被拒、一般使用者寫 `task_definitions` 被拒而管理員成功、`age = -1` 被拒、訊息長度與 sender、報告不可修改、xp 每次最多 +100、匿名統計每次只能 +1 且只有管理員可讀、後台操作紀錄不能竄改等。

### 查詢效能（Query Explain）

```bash
cd firebase && npm run explain -- --email demo@cometalk.test --mood sad
```

印出「依心情篩選」使用的索引與讀取次數，以及 `count()` 聚合和舊寫法（下載 50 份）的比較。模擬器不支援 explain，需連正式專案。

### 手動測試

完整清單見 [docs/FIREBASE_AUTH_FIRESTORE_SETUP.md](docs/FIREBASE_AUTH_FIRESTORE_SETUP.md#手動測試清單)。

### 測試入口與帳號

| 角色 | 入口 | 帳號 | 密碼 |
|------|------|------|------|
| 一般使用者 | iOS App（TestFlight：https://testflight.apple.com/join/hBfjDHwT） | `demo@cometalk.test` | `Demo!123` |
| 管理員 | 網頁管理後台：https://come-talk.web.app（或本機 `cd firebase && npm run admin:serve` → http://localhost:5050） | `admin@cometalk.test` | `Admin!123` |
| 開發測試 | 本機模擬器：http://localhost:5050/?emulator=1 | 模擬器內建立的帳號 | — |

- 一般使用者帳號由 `npm run seed` 建立（含完整個人資料與 60 份示範報告）；管理員帳號由 `npm run set-admin` 建立並加上 `admin` 權限。
- 管理員**讀不到**任何使用者的個人資料與統整報告（Security Rules 限制），只能維護任務、裝飾與求助資源。

> 管理後台的 Firebase Web 設定值在 [`firebase/admin/index.html`](firebase/admin/index.html) 裡，使用前請把 `<FIREBASE_WEB_API_KEY>`、`<FIREBASE_PROJECT_ID>`、`<FIREBASE_WEB_APP_ID>` 換成實際值。

## 繳交打包

```bash
scripts/package.sh
```

依老師規範產生 `dist/ComeTalk_期末專案.zip`（01～08 目錄結構）。只打包已 commit 的檔案，並自動檢查壓縮檔內沒有金鑰、`node_modules`、log，且小於 50 MB。組員產出的 01、04、08 檔案放在 [`deliverables/`](deliverables/README.md)。

## 專案結構（摘要）

```
Come_Talk/                 ← repo 根目錄
├── Come_Talk/             ← iOS App 原始碼（App／Cloud／AI／UI／Scene3D）
├── Come_Talk.xcodeproj/
├── firebase/              ← 後端：rules、indexes、測試、腳本、種子資料、管理後台
└── docs/                  ← 架構、結構、API、Firebase 設定文件
```

詳細目錄見 [docs/STRUCTURE.md](docs/STRUCTURE.md)。

## 團隊分工

| 成員 | 學號 | 負責項目 | 分工比例 |
|------|------|----------|----------|
| 呂允仁（GitHub：William Lu／Eight Lu） | 4112056015 | iOS App 開發、Firebase 後端、規格書、簡報、README、發佈與打包 | 40% |
| 張哲維 | 4112056012 | 安全性分析、效能分析（04 查詢優化與安全防禦驗證報告） | 30% |
| 楊珽鈞（GitHub：Normad2005） | 4112056007 | App UI/UX 設計與改進（PR #1：像素小島、Aria 插圖與動畫） | 30% |

## Git 紀錄

截至 2026-12-15 的完整 commit 紀錄（`git log --graph`，從 initial commit 到最終版）。楊珽鈞的 UI 改版以 Pull Request #1 合併。

![Git commit 紀錄](docs/images/git_log.png)

查看最新紀錄：

```bash
git log --oneline --graph
```
