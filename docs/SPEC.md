# Come Talk 系統與資料庫設計規格書

> 交付檔名：`01_系統與資料庫設計規格書.pdf`
> 對應老師規範：**Mode B 自由選用技術棧（BaaS / NoSQL：Firebase）**

| 項目 | 內容 |
|------|------|
| 組別 | 4112056015、4112056012、4112056007 |
| 專案名稱 | Come Talk（情緒小島） |
| 組員 | 呂允仁（4112056015）：iOS App 開發、Firebase 後端、規格書、簡報、發佈與打包<br>張哲維（4112056012）：安全性分析、效能分析（04 報告）<br>楊珽鈞（4112056007）：App UI/UX 設計與改進 |
| 版本 | v1.0（2026-12-11） |
| 原始碼 | GitHub `Eight826/Come_Talk` |
| 試用 | Apple TestFlight：https://testflight.apple.com/join/hBfjDHwT（測試帳號見 `07_README.md`） |

---

## 1. 專案概述

### 1.1 背景與痛點

- 大學生面對課業、人際、家庭壓力時，常常「想說但不知道跟誰說」，或覺得事情「還沒嚴重到要找諮商」。
- 傳統日記或心情 App 需要使用者自己整理文字，門檻高、難持續。
- 有危機時，使用者不一定知道該打哪支專線。

### 1.2 解決方式

Come Talk 是一個 iOS App：使用者和 AI 陪伴者 **Aria** 聊天，聊完按「統整」由 AI 整理重點與心情，並讓一座 3D **心情小島**成長，用遊戲化（等級、任務、裝飾）幫助使用者持續回來照顧自己。

| 痛點 | 對應功能 |
|------|----------|
| 不知道怎麼開口 | 聊天開場的 4 個開頭、AI 用動機式晤談（MI）技巧追問 |
| 難以持續 | 每日任務、心情打卡、連續天數、小島成長與裝飾 |
| 聊完就忘 | 統整報告存入歷史，可依心情篩選、看近 7 天心情週曆 |
| 危機時不知找誰 | 聊天室救生圈按鈕、危機關鍵字偵測後 AI 主動提供專線；管理員可即時更新求助資源 |

### 1.3 目標使用者與角色

| 角色 | 說明 | 使用介面 |
|------|------|----------|
| 一般使用者 | 學生；註冊後聊天、打卡、領任務、看歷史 | iOS App |
| 管理員 | 課程或諮商中心人員；維護任務、裝飾解鎖等級、求助資源，查看匿名使用統計 | 網頁管理後台 |
| 訪客 | 未登入者；只能讀求助資源 | iOS App（登入前） |

---

## 2. 功能樹狀圖（WBS）

```mermaid
flowchart LR
    root["Come Talk"]

    root --> A["帳號"]
    A --> A1["Email 註冊／登入"]
    A --> A2["Apple／Google 登入"]
    A --> A3["忘記密碼（寄重設信）"]
    A --> A4["完成／編輯個人資料（4 步）"]

    root --> B["首頁：心情小島"]
    B --> B1["3D 小島（旋轉、縮放）"]
    B --> B2["等級與經驗值"]
    B --> B3["今日小目標"]
    B --> B4["裝飾放置、收回、旋轉"]
    B --> B5["連續天數"]
    B --> B6["日夜天空與天氣（依心情變化）"]

    root --> C["聊天"]
    C --> C1["與 Aria 對話（Gemini）"]
    C --> C2["開場引導與快速回覆"]
    C --> C3["危機偵測與求助資源"]
    C --> C4["統整報告＋心情判讀（+50 XP）"]

    root --> D["任務"]
    D --> D1["心情打卡"]
    D --> D2["每日任務（即時進度）"]
    D --> D3["成長里程碑"]
    D --> D4["領取 XP（交易防重複）"]

    root --> E["歷史"]
    E --> E1["統整報告列表（每頁 20 筆）"]
    E --> E2["依心情篩選"]
    E --> E3["近 7 天心情週曆"]
    E --> E4["刪除報告"]

    root --> F["個人"]
    F --> F1["個人資料"]
    F --> F2["外觀（淺色／深色／系統）"]
    F --> F3["重新觀看教學"]
    F --> F4["登出"]

    root --> G["管理後台（網頁）"]
    G --> G1["任務定義：新增、停用、排序"]
    G --> G2["裝飾目錄：解鎖等級"]
    G --> G3["求助資源：新增、停用、排序"]
```

---

## 3. 技術選型

| 層級 | 技術 | 選用理由 |
|------|------|----------|
| 行動前端 | SwiftUI（iOS 17.6+）、Swift 5 語言模式、MVVM + `@Observable` | 原生效能與流暢動畫；3D 小島需要 SceneKit |
| 3D | SceneKit | 系統內建，不需額外引擎 |
| 網頁後台 | 單一 HTML + Firebase JS SDK | 不需建置流程，任何電腦用瀏覽器即可操作 |
| 身分驗證 | Firebase Authentication（Email／Apple／Google） | 密碼由 Google 端雜湊保存；支援第三方登入 |
| 資料庫 | Cloud Firestore（NoSQL 文件資料庫） | 即時監聽（Realtime Listener）、離線快取、Security Rules 伺服器端權限 |
| AI | Firebase AI Logic → Gemini 2.5 Flash（失敗退回 Flash-Lite） | API 金鑰不放在 App 內；支援結構化輸出（統整報告） |
| App 驗證 | Firebase App Check（Release：App Attest） | 確認請求來自正版 App，防止 AI 額度被盜用 |
| 測試／工具 | Node.js、Firebase Emulator、mocha、firebase-admin | Security Rules 自動化測試、種子資料、查詢效能分析 |

> 為什麼不用自建 REST 伺服器：本專案採 **BaaS** 架構，Firestore 的 Security Rules 就是伺服器端的權限層，每一個讀寫都在 Google 伺服器驗證；省下自建伺服器的維運成本，把時間花在使用者體驗與安全規則上。完整說明見 [api_doc.md §1](api_doc.md)。

---

## 4. 系統架構

### 4.1 三層架構

```mermaid
flowchart LR
    subgraph client["① 展示層（Client）"]
        ios["iOS App（SwiftUI）<br/>View → ViewModel → Repository"]
        admin["網頁管理後台<br/>admin/index.html"]
    end

    subgraph logic["② 邏輯／服務層（Google Cloud・Firebase）"]
        auth["Firebase Auth<br/>發 ID Token"]
        rules["Firestore Security Rules<br/>權限與欄位驗證"]
        ai["Firebase AI Logic<br/>Gemini 2.5 Flash"]
        appcheck["App Check<br/>App Attest"]
    end

    subgraph data["③ 資料層"]
        fs[("Cloud Firestore<br/>10 個實體")]
    end

    ios -- "登入" --> auth
    admin -- "登入（admin claim）" --> auth
    ios -- "讀寫（帶 ID Token）" --> rules
    admin -- "讀寫目錄資料" --> rules
    rules --> fs
    ios -- "聊天／統整" --> appcheck --> ai
    fs -. "即時推送（snapshot listener）" .-> ios
    fs -. "即時推送" .-> admin
```

### 4.2 雲端部署拓撲

```mermaid
flowchart LR
    phone["iPhone<br/>（4G／5G／Wi-Fi）"] -- "HTTPS／gRPC + TLS" --> gfe["Google Front End"]
    pc["電腦瀏覽器<br/>管理後台"] -- "HTTPS" --> gfe
    gfe --> authsvc["Firebase Auth"]
    gfe --> firestore[("Cloud Firestore<br/>專案 come-talk")]
    gfe --> vertex["Firebase AI Logic<br/>→ Gemini"]
    tf["Apple TestFlight<br/>（App 發佈）"] -. "安裝" .-> phone
    web["admin/index.html<br/>（瀏覽器開啟，localhost:5050）"] -.-> pc
```

- App 不直連資料庫帳密：所有請求都帶 Firebase ID Token，由 Security Rules 判斷權限。
- AI 金鑰不在 App 內：App 呼叫 Firebase AI Logic，由 Google 端代為呼叫 Gemini，並受 App Check 保護。

### 4.3 App 內部分層

| 層級 | 職責 | 不可做的事 |
|------|------|------------|
| View（SwiftUI） | 畫面排版、綁定 ViewModel | 直接呼叫 Firestore／Auth |
| ViewModel | 畫面狀態、協調 Repository／Service | 直接操作 UI 元件 |
| Repository（`Cloud/Repositories/`） | Firestore 讀寫與序列化 | 持有畫面狀態 |
| Service（`AI/Services/`、`Cloud/Auth/`） | Gemini、Firebase Auth 呼叫 | 持有畫面狀態 |

詳細目錄見 [STRUCTURE.md](STRUCTURE.md)、[ARCHITECTURE.md](ARCHITECTURE.md)。

---

## 5. 資料庫設計（NoSQL：10 個核心實體）

### 5.1 集合結構圖

Firestore 以「集合／文件」組織資料。使用者私有資料放在 `users/{uid}` 底下的子集合（父子巢狀），全域目錄放在根集合，並以 ID 參照（例如 `task_progress.taskId` → `task_definitions`）。

```mermaid
erDiagram
    USERS ||--o{ MESSAGES : "子集合（暫存）"
    USERS ||--o{ CHAT_HISTORY : "子集合"
    USERS ||--|| ISLAND_STATE : "子集合 island/state"
    USERS ||--o{ DECORATIONS : "子集合"
    USERS ||--o{ TASK_PROGRESS : "子集合"
    USERS ||--o{ MOOD_LOGS : "子集合"
    TASK_DEFINITIONS ||--o{ TASK_PROGRESS : "taskId 參照"
    DECORATION_CATALOG ||--o{ DECORATIONS : "kindId 參照"
    CHAT_HISTORY ||--o| MOOD_LOGS : "sessionId 參照"

    USERS {
        string uid PK "= Auth UID"
        string email
        string displayName
        int age "13-120"
        string gender "male/female/other/preferNotToSay"
        string reasonForUse
        string authProvider "email/google/apple"
        timestamp createdAt
        timestamp updatedAt
    }
    MESSAGES {
        string id PK "訊息 UUID"
        string text "<= 2000 字"
        string sender "user/assistant"
        timestamp createdAt
    }
    CHAT_HISTORY {
        string sessionId PK
        timestamp savedAt
        string summary "<= 20000 字"
        int messageCount
        string mood "normal/happy/sad/angry"
    }
    ISLAND_STATE {
        string id PK "固定 state"
        int xp "只增不減，每次 <= +100"
        int sessionCount
        string stage "egg/hatched"
        string mood
    }
    DECORATIONS {
        string id PK "x_y_z"
        string kindId FK
        int x
        int y
        int z
        int rotationSteps "0-3"
    }
    TASK_PROGRESS {
        string id PK "taskId-yyyy-MM-dd 或 taskId-milestone"
        string taskId FK
        string dateKey
        int progress
        bool completed
        bool claimed "不可由 true 改回 false"
    }
    MOOD_LOGS {
        string id PK "自動 ID"
        string mood
        string source "summary/checkin"
        string sessionId FK "選填"
        timestamp createdAt
    }
    TASK_DEFINITIONS {
        string taskId PK
        string title
        string type "daily/milestone"
        int rewardXP "0-100"
        bool isActive
        int order
        string metric "summary/checkin/sessions"
        int goal
    }
    DECORATION_CATALOG {
        string kindId PK "smallTree/bigTree/bench/lamp/path"
        string name
        int unlockLevel "1-100"
        bool isActive
    }
    HELP_RESOURCES {
        string id PK
        string name
        string phone
        string hours
        string scope "campus/national"
        int order
        bool isActive
    }
```

### 5.2 實體說明

| # | 實體 | 路徑 | 誰能寫 | 說明 |
|---|------|------|--------|------|
| 1 | 使用者 | `users/{uid}` | 本人 | 個人資料；文件 ID 即 Auth UID |
| 2 | 暫存訊息 | `users/{uid}/messages/{id}` | 本人 | 聊天進行中的訊息；統整後清空（隱私考量，不長期保存逐字稿） |
| 3 | 統整報告 | `users/{uid}/chat_history/{sessionId}` | 本人，**建立後不可修改** | AI 整理的重點與心情 |
| 4 | 島嶼狀態 | `users/{uid}/island/state` | 本人，xp 只增不減 | 等級 = `xp / 100 + 1` |
| 5 | 裝飾放置 | `users/{uid}/decorations/{x_y_z}` | 本人 | 文件 ID 為座標，同一格只能放一個 |
| 6 | 任務進度 | `users/{uid}/task_progress/{taskId-日期}` | 本人，已領取不可改回 | 每日任務以日期區分，里程碑用 `-milestone` |
| 7 | 心情紀錄 | `users/{uid}/mood_logs/{autoId}` | 本人，**只能新增** | 打卡與統整的心情軌跡 |
| 8 | 任務定義 | `task_definitions/{taskId}` | 管理員 | 全域任務清單 |
| 9 | 裝飾目錄 | `decoration_catalog/{kindId}` | 管理員 | 各裝飾的解鎖等級 |
| 10 | 求助資源 | `help_resources/{id}` | 管理員（所有人可讀） | 校內／全國專線 |
| 11 | 匿名使用統計 | `daily_stats/{yyyy-MM-dd}` | 登入者只能把計數器 +1；**只有管理員可讀** | 每日活躍、新註冊、統整、打卡、危機提示次數與心情分布；不含 uid 與任何內容 |
| 12 | 後台操作紀錄 | `admin_logs/{autoId}` | 管理員，**只能新增** | 誰在何時改了哪一筆目錄；不可修改或刪除 |

### 5.3 為什麼這樣設計（NoSQL 建模理由）

- **以使用者為根的子集合**：所有私有資料都在 `users/{uid}` 底下，Security Rules 只要一條 `isOwner(uid)` 就能保護整棵樹；刪帳號時也容易清除。
- **全域目錄獨立成根集合**：任務、裝飾、求助資源由管理員統一維護，所有使用者共用一份，改一次全部即時生效。
- **可預期的文件 ID**：`decorations/{x_y_z}`、`task_progress/{taskId-日期}` 讓同一筆資料重複寫入時只會覆蓋、不會重複（冪等），也能直接用 ID 讀取，不需查詢。
- **統計與個資分離**：管理員讀不到 `users/` 底下任何資料，後台總覽改讀 `daily_stats`。這份集合只有計數器，App 在統整、打卡、註冊、偵測到危機字眼時用 `FieldValue.increment(1)` 累加；Rules 限制每次只能把 1～3 個計數器各 +1，也不能寫入其他欄位，所以就算統計被看到，也無法回推到任何人。
- **後台修改可追溯**：後台每次新增、修改、上下架、排序、刪除，都和一筆 `admin_logs` 放在同一個 WriteBatch，要嘛一起成功、要嘛一起失敗；Rules 要求紀錄裡的 `by` 等於登入者 email、`at` 等於伺服器時間，而且紀錄不能修改或刪除。
- **適度反正規化**：心情同時存在 `chat_history.mood`（方便歷史頁篩選）和 `mood_logs`（完整心情軌跡），兩者在同一個批次寫入，不會不一致。

---

## 6. 資料一致性策略

| 情境 | 作法 | 保證 |
|------|------|------|
| 統整完成：同時寫報告、心情紀錄、島嶼 XP | 單一 `WriteBatch`（[api_doc §3.1](api_doc.md)） | 全部成功或全部失敗；失敗時不刪聊天訊息，可重試 |
| 領取任務 XP | `runTransaction` 讀任務定義、進度、島嶼狀態後再寫（[api_doc §3.2](api_doc.md)） | 兩台裝置同時領取時，只有一筆成功，XP 不會重複發放 |
| 防止竄改 XP | Rules：`xp` 只能增加，每次最多 +100 | 就算 App 被修改也無法刷經驗值 |
| 報告不可竄改 | Rules：`chat_history` 的 `update` 一律拒絕 | 統整內容建立後固定 |
| 心情紀錄 | Rules：`mood_logs` 只能新增，不可修改或刪除 | 保留完整軌跡 |
| 已領取狀態 | Rules：`claimed` 不能由 true 改回 false | 防止重複領取 |
| 欄位格式 | Rules 驗證型別與範圍（例如 `age` 13–120、`text` ≤ 2000 字、列舉值） | 髒資料進不了資料庫 |

---

## 7. 查詢與索引設計

| 畫面 | 查詢 | 索引 |
|------|------|------|
| 歷史列表 | `chat_history` orderBy `savedAt` desc，limit 20，游標分頁 | 單欄位（自動） |
| 歷史依心情篩選 | where `mood` == x，orderBy `savedAt` desc | **複合索引**（mood ASC, savedAt DESC） |
| 任務列表（即時） | `task_definitions` where `isActive` == true，orderBy `order` | **複合索引**（isActive ASC, order ASC） |
| 統整次數 | `count()` 聚合，只回傳數字 | 不需下載文件 |
| 連續天數、近 7 天週曆 | `chat_history` where `savedAt` ≥ N 天前 | 單欄位（自動） |

索引定義檔：[`firebase/firestore.indexes.json`](../firebase/firestore.indexes.json)。
**索引前後的實測（摘自 04 報告 §2.4、§2.8）**：歷史頁「依心情篩選」第一頁，單一使用者 5,000 份報告時：

| 寫法 | 中位數耗時 | 計費讀取 | 傳輸量 |
|------|-----------:|---------:|-------:|
| A 全部下載後在 App 篩選（索引前） | 341.11 ms | 5,000 次 | 1.1 MB |
| B 單欄位索引＋App 排序（索引前） | 92.69 ms | 1,270 次 | 278.7 KB |
| **C 複合索引＋limit 20（索引後，現行）** | **15.50 ms** | **20 次** | **4.4 KB** |

- C 在 60～5,000 份四種資料量下耗時都約 15.5 ms，不隨資料量成長。
- 正式專案實測：缺少複合索引的查詢直接回 `400 FAILED_PRECONDITION`；我們宣告的 (mood, savedAt) 索引已部署可用。
- 統整次數改用 `count()` 聚合後，讀取次數從 50 次降到 1～5 次，也修正了報告超過 50 份時次數卡住的問題。
- 量測方法與完整數據見 `04_查詢優化與安全防禦驗證報告.pdf`；本機重跑：`cd firebase && npm run explain`。

---

## 8. 安全設計

| 項目 | 作法 |
|------|------|
| 身分驗證 | Firebase Auth 發 ID Token，每個請求都附帶；未登入只能讀求助資源 |
| 授權（相當於後端的中介層） | Firestore Security Rules：本人只能讀寫自己的資料；管理員以 custom claim `admin` 判斷，**且讀不到任何使用者資料** |
| 密碼保存 | 由 Firebase Auth 以加鹽 scrypt 雜湊保存，App 與資料庫都不保存密碼 |
| 防注入 | 不組字串查詢；Firestore SDK 以型別化參數傳遞條件，Rules 再驗證欄位型別與範圍 |
| 金鑰管理 | `GoogleService-Info.plist`、`serviceAccountKey.json` 已列入 `.gitignore`，repo 只放範本 |
| AI 濫用防護 | App Check（Release 用 App Attest），只接受正版 App 的請求 |
| 心理安全 | 危機關鍵字偵測（`AI/Safety/CrisisDetector.swift`）觸發後，AI 會提供求助專線；聊天室隨時可開求助資源 |
| 自動化驗證 | `npm run test:rules`：29 個 Security Rules 測試案例（未登入被拒、讀別人資料被拒、xp 超過上限被拒等） |

**驗證結果（摘自 04 報告第 3、4 章）**

| 項目 | 結果 |
|------|------|
| 未帶 Token、偽造 Token、越權讀取、管理員讀心理資料、一般使用者寫全域資料 | 全部被 Security Rules 攔截（403）；格式錯誤的 Token 回 401 |
| 注入測試（`sad' \|\| '1'=='1`、`{"$ne": null}`） | 不被解譯，並被欄位驗證擋下 |
| 自動化測試 | 規則單元測試 35 項、Postman 55 個斷言全部通過；滲透測試 17 項 |
| 風險評估 | 主動找出 8 項潛在風險：中 3、低 5，沒有高風險，也沒有任何一項能讀取或修改他人資料 |

### 8.1 與自建後端的對應

本專案沒有 Spring Boot／Node.js 這類自建後端。下表說明老師在 06 列出的後端要求，在 BaaS 架構下由什麼負責。

| 老師列的後端要求 | 自建後端的常見作法 | Come Talk（Firebase BaaS）的對應 | 驗證 |
|------|------|------|------|
| 分層架構 | Controller／Service／Repository／Entity | App 端：View → ViewModel → Repository（`Cloud/Repositories/`）→ Firestore SDK。伺服器端沒有自寫的 Controller，權限檢查與欄位驗證由 Security Rules 在 Google 伺服器執行 | `docs/api_doc.md` §2 |
| JWT 驗證過濾器／中介軟體 | Spring Security Filter、Express middleware | Firebase Auth 簽發 RS256 簽章的 ID Token（效期 1 小時，由 SDK 自動更新）。每個請求都帶 Token，由 Google 端驗證簽章；Security Rules 再以 `request.auth.uid`、`request.auth.token.admin` 判斷身分與角色，沒有任何一條 `allow` 成立就拒絕 | 04 報告 §3.2：T01～T11、正式專案 C1～C3 |
| CORS 跨域設定 | `@CrossOrigin`、`WebMvcConfigurer` | 沒有自建的 API 網域，所以不需要設定 CORS：iOS App 用原生 SDK 連線，不受瀏覽器同源政策限制；網頁管理後台用 Firebase JS SDK 呼叫 Google 的 API 端點，跨域標頭由 Google 端提供。不論請求從哪個網域發出，能讀寫什麼仍由 Security Rules 決定 | 04 報告 §3.8、T07 |
| 交易鎖（防重複扣減／搶位） | `@Transactional` 搭配悲觀鎖或 `@Version` 樂觀鎖 | 領取任務 XP 用 `runTransaction`（`TaskRepository.claim`）：交易內先讀任務定義、進度與島嶼狀態再寫入，Firestore 以樂觀並行控制偵測衝突並自動重試（最多 5 次），重試時讀到 `claimed == true` 就失敗，XP 不會重複發放。統整完成用單一 `WriteBatch` 原子寫入三個集合。Security Rules 另外限制 `claimed` 不可回退、`xp` 每次最多 +100 | `docs/api_doc.md` §3；規則測試「任務進度」「島嶼狀態」群組 |


---

## 9. 主要流程

### 9.1 聊天與統整

```mermaid
sequenceDiagram
    actor U as 使用者
    participant App as iOS App
    participant FS as Firestore
    participant AI as Gemini（AI Logic）

    U->>App: 輸入訊息
    App->>FS: 寫入 messages
    App->>AI: 送出對話（含危機協議，若偵測到）
    AI-->>App: Aria 回覆
    App->>FS: 寫入 messages（assistant）
    U->>App: 按「統整」
    App->>AI: 要求結構化統整＋心情判讀
    AI-->>App: 統整報告、mood
    App->>FS: WriteBatch：chat_history + mood_logs + island（+50 XP）
    App->>FS: 清空 messages
    App-->>U: 顯示統整報告，小島成長
```

### 9.2 跨端即時同步（Live Demo 劇本）

```mermaid
sequenceDiagram
    actor Admin as 管理員（電腦）
    participant Web as 管理後台
    participant FS as Firestore
    participant App as iOS App（任務頁）

    Admin->>Web: 新增每日任務
    Web->>FS: set task_definitions/{id}
    FS-->>App: snapshot listener 推送
    App-->>App: 任務列表自動出現新任務（不需重整）
```

---

## 10. 前端技術重點

| 項目 | 實作 |
|------|------|
| 本地快取 | Firestore 離線快取（iOS SDK 預設開啟）；外觀、教學進度等偏好存在 `UserDefaults` |
| 表單防呆 | Email 格式、密碼至少 6 字＋強度提示、兩次密碼一致、年紀 13–120、必選欄位未填無法下一步；送出中按鈕停用防連點 |
| 分頁加載 | 歷史列表每頁 20 筆，捲到最後一列自動載入下一頁（游標分頁） |
| 即時同步 | 任務定義、任務進度、聊天訊息用 snapshot listener |
| 效能 | 分頁保留不重建、看不到的 3D 場景暫停、裝飾縮圖一次性渲染、背景光球不用模糊濾鏡 |
| 無障礙 | 觸控區至少 44pt、支援「減少動態」、VoiceOver 標籤 |

### 10.1 介面設計

UI/UX 由楊珽鈞負責：像素風格的小島天空、Aria 心情插圖與 3D 眼睛動畫、日夜與天氣變化，並在每一頁加入第一次使用的教學導覽。以下為示範帳號（60 份示範報告）實際執行畫面。

<div class="shots">
<figure><img src="images/app_splash.jpg"><figcaption>啟動畫面</figcaption></figure>
<figure><img src="images/app_home.jpg"><figcaption>首頁：3D 心情小島</figcaption></figure>
<figure><img src="images/app_tasks.jpg"><figcaption>任務：心情打卡與 XP</figcaption></figure>
<figure><img src="images/app_chat.jpg"><figcaption>聊天與教學導覽</figcaption></figure>
<figure><img src="images/app_history.jpg"><figcaption>歷史：7 天心情與篩選</figcaption></figure>
<figure><img src="images/app_summary.jpg"><figcaption>統整報告</figcaption></figure>
<figure><img src="images/app_profile.jpg"><figcaption>個人：資料與外觀</figcaption></figure>
</div>

---

## 11. API 規格

完整的資料操作、權限、交易與錯誤碼對應見 [api_doc.md](api_doc.md)（交付檔名 `02_api_doc.md`）。

---

## 12. 交付文件對照

| 老師要求 | 交付檔案 |
|----------|----------|
| 01 系統與資料庫設計規格書 | 本文件 |
| 02 API 規格 | `02_api_doc.md` |
| 03 種子資料與安全規則 | `03_db_seed_and_rules/`（`seed.json`、`firestore.rules`、`firestore.indexes.json`） |
| 04 查詢優化與安全防禦驗證報告 | `04_查詢優化與安全防禦驗證報告.pdf` |
| 05 前端原始碼 | `05_frontend_app/`（iOS App、網頁管理後台） |
| 06 後端 | `06_backend_server/`（Firebase 規則測試、種子與管理腳本；對應說明見 §8.1） |
| 07 環境建置手冊 | `07_README.md` |
| 08 期末簡報 | `08_期末成果發表簡報.pptx` |
