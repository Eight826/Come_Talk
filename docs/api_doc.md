# Come Talk API 文件

## 1. 架構說明：BaaS，沒有自建 REST 伺服器

Come Talk 採 **Backend-as-a-Service（Firebase）** 架構：

```
iOS App（SwiftUI）
  ├─ Firebase Auth ─────────────── 身分驗證（Email／Google／Apple）→ ID Token
  ├─ Cloud Firestore（NoSQL）────── 資料存取；權限由 Security Rules 在伺服器端判斷
  ├─ Firebase AI Logic（Gemini）── 聊天回覆、統整報告（API key 不在 App 內）
  └─ Firebase App Check ────────── 確認請求來自正版 App（Debug Provider／App Attest）

網頁管理後台（firebase/admin/index.html）── Firebase JS SDK，需 admin claim
管理腳本（firebase/scripts/*.mjs）────────── firebase-admin（服務帳戶，不受 Rules 限制）
```

- **沒有自己寫的伺服器或 REST endpoint**。App 用 Firebase SDK 直接讀寫 Firestore；SDK 底層走 gRPC，對應 [Firestore REST API](https://firebase.google.com/docs/firestore/reference/rest)。
- **測試**：各端點的授權與注入測試（Postman 33 個請求、55 個斷言）與規則單元測試結果見 `04_查詢優化與安全防禦驗證報告.pdf` 第 3 章（報告實測時為 29 項；之後加入匿名統計與操作紀錄，現為 35 項）。
- **「API 權限」= Firestore Security Rules**（[`firebase/firestore.rules`](../firebase/firestore.rules)），每一個讀寫都在 Google 伺服器端驗證，App 端無法繞過。
- **App 內的分層**：View → ViewModel → Repository（`Cloud/Repositories/`）→ Firestore SDK。下表的「位置」欄就是實際呼叫的 Repository 方法。

### 角色

| 角色 | 判斷方式 | 能做什麼 |
|------|----------|----------|
| 訪客 | `request.auth == null` | 只能讀 `help_resources` |
| 本人 | `request.auth.uid == {uid}` | 讀寫自己的 `users/{uid}` 與所有子集合；讀全域目錄 |
| 管理員 | `request.auth.token.admin == true`（custom claim，以 `npm run set-admin` 設定） | 寫 `decoration_catalog`、`task_definitions`、`help_resources`；**讀不到任何使用者資料** |
| 管理腳本 | firebase-admin 服務帳戶 | 不受 Rules 限制，只在開發者電腦上執行（seed、set-admin、explain） |

---

## 2. 資料操作一覽

路徑中 `{uid}` 為 Firebase Auth UID。「權限」欄為 Security Rules 的條件。

### 2.1 使用者資料 `users/{uid}`

主要欄位：`email`、`displayName?`、`age?`（13–120 整數）、`gender?`（male／female／other／preferNotToSay）、`reasonForUse?`、`photoURL?`、`authProvider?`（email／google／apple）、`createdAt`、`updatedAt`

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 註冊或 Email 登入後確保 profile 存在 | `get` 後 `set`（只含 email、authProvider）或 `update`（updatedAt） | 本人 + 欄位驗證 | `UserRepository.ensureProfileExists` |
| OAuth 首次登入建立／更新 | `set`／`update` | 本人 + 欄位驗證 | `UserRepository.ensureOAuthProfile` |
| 補完個人資料 | `update`（displayName, age, gender, reasonForUse） | 本人 + age 13–120 | `UserRepository.completeProfile` |
| 更新最後登入 | `update`（updatedAt） | 本人 | `UserRepository.touchLastLogin` |
| 讀取 profile | `get` | 本人 | `UserRepository.fetchProfile` |

### 2.2 暫存訊息 `users/{uid}/messages/{messageId}`

主要欄位：`id`、`text`（字串，≤ 2000 字）、`sender`（user／assistant）、`createdAt`、`quickReplies?`

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 送出訊息 | `set`（文件 ID = 訊息 UUID） | 本人 + text ≤ 2000 + sender 合法 | `ChatMessageRepository.saveMessage` |
| 即時同步 | `onSnapshot`（orderBy createdAt, limit 200） | 本人 | `ChatMessageRepository.observeMessages` |
| 讀取（孤兒清理） | `get`（collection） | 本人 | `ChatMessageRepository.loadMessages` |
| 結束聊天清空 | `WriteBatch.delete`（每批 ≤ 500） | 本人 | `ChatMessageRepository.deleteAllMessages` |

### 2.3 統整報告 `users/{uid}/chat_history/{sessionId}`

主要欄位：`savedAt`、`summary`、`messageCount?`、`mood?`（normal／happy／sad／angry）

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 統整完成（見 §3.1） | `WriteBatch.set` | 本人；**建立後不可修改** | `ChatHistoryRepository.archiveSummary` |
| 歷史分頁 | `get`（orderBy savedAt desc, limit 20, `start(afterDocument:)`） | 本人 | `ChatHistoryRepository.loadPage` |
| 依心情篩選 | `get`（where mood == x, orderBy savedAt desc；複合索引） | 本人 | `ChatHistoryRepository.loadPage(mood:)` |
| 統整次數 | `count()` 聚合（`source: .server`） | 本人 | `ChatHistoryRepository.historyCount` |
| 統整次數（舊寫法，效能對比用） | `get`（limit 50）後計數 | 本人 | `ChatHistoryRepository.historyCountLegacy` |
| 連續天數 | `get`（where savedAt ≥ 30 天前） | 本人 | `ChatHistoryRepository.loadSessions(since:)` |
| 跨 session 摘要（目前關閉） | `get`（limit 2） | 本人 | `ChatHistoryRepository.loadRecentSummaries` |
| 刪除報告 | `delete` | 本人 | `ChatHistoryRepository.deleteSession` |

### 2.4 島嶼狀態 `users/{uid}/island/state`

主要欄位：`xp`、`sessionCount`、`stage`（egg／hatched）、`mood`、`updatedAt`。等級 = `xp / 100 + 1`。

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 讀取 | `get` | 本人 | `IslandStateRepository.fetch` |
| 舊帳號初始化 | `set`（xp ≤ 100） | 本人；建立時 xp ≤ 100 | `IslandStateRepository.bootstrap` |
| 統整 +50 XP、+1 次 | `WriteBatch.set(merge)` + `FieldValue.increment` | 本人；xp 只增不減，每次 ≤ +100 | `ChatHistoryRepository.archiveSummary` |
| 領取任務 XP | `runTransaction` 內 `update` | 同上 | `TaskRepository.claim` |

### 2.5 裝飾放置 `users/{uid}/decorations/{x_y_z}`

主要欄位：`kindId`（smallTree／bigTree／bench／lamp／path）、`x`、`y`、`z`、`rotationSteps`（0–3）、`placedAt`

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 載入 | `get`（collection） | 本人 | `DecorationRepository.loadPlacements` |
| 放置／旋轉 | `set` | 本人 + kindId、座標、旋轉驗證 | `DecorationRepository.save` |
| 收回 | `delete` | 本人 | `DecorationRepository.delete` |
| UserDefaults 舊資料遷移 | `WriteBatch.set` | 本人 | `DecorationRepository.saveAll` |

### 2.6 任務進度 `users/{uid}/task_progress/{taskId-yyyy-MM-dd}`

主要欄位：`taskId`、`dateKey`（yyyy-MM-dd 或 milestone）、`progress`、`completed`、`claimed`、`claimedAt?`。里程碑任務的文件 ID 為 `{taskId}-milestone`。

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 即時進度 | `onSnapshot`（where dateKey in [今天, milestone]） | 本人 | `TaskRepository.observeProgress` |
| 統整／打卡後累積進度 | `runTransaction`（讀後 `set(merge)`；已領取不動） | 本人；建立時 claimed 必為 false | `TaskRepository.recordSummaryCompleted / recordCheckin` |
| 領取獎勵（見 §3.2） | `runTransaction` | 本人；claimed 不可由 true 改回 false | `TaskRepository.claim` |

### 2.7 心情紀錄 `users/{uid}/mood_logs/{autoId}`

主要欄位：`mood`、`source`（summary／checkin）、`sessionId?`、`createdAt`

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 今天心情打卡 | `add` | 本人 + mood／source 合法；**只能新增** | `MoodLogRepository.addCheckin` |
| 統整時記錄心情 | `WriteBatch.set` | 同上 | `ChatHistoryRepository.archiveSummary` |

### 2.8 裝飾目錄 `decoration_catalog/{kindId}`

主要欄位：`name`、`unlockLevel`（≥ 1）、`isActive`

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| App 讀取 | `get`（collection） | 登入者 | `DecorationRepository.loadCatalog` |
| 後台列表 | `onSnapshot` | 登入者 | `admin/index.html` |
| 後台新增／編輯／上下架／調整等級／刪除 | `WriteBatch`（`set`／`update`／`delete` + 一筆 `admin_logs`） | 管理員 + 欄位驗證 | `admin/index.html` |

### 2.9 任務定義 `task_definitions/{taskId}`

主要欄位：`title`、`type`（daily／milestone）、`rewardXP`（0–100）、`isActive`、`order`；擴充 `metric`（summary／checkin／sessions）、`goal`（≥ 1）

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| App 即時列表 | `onSnapshot`（where isActive == true, orderBy order；複合索引） | 登入者 | `TaskRepository.observeActiveDefinitions` |
| 累積進度前讀取 | `get`（where isActive == true） | 登入者 | `TaskRepository.record` |
| 後台列表 | `onSnapshot`（orderBy order） | 登入者 | `admin/index.html` |
| 後台新增／編輯／上下架／刪除 | `WriteBatch`（`set`／`update`／`delete` + 一筆 `admin_logs`） | 管理員 + rewardXP ≤ 100 | `admin/index.html` |
| 後台排序 | `WriteBatch.update`（交換兩筆 order + 一筆 `admin_logs`） | 管理員 | `admin/index.html` |

### 2.10 求助資源 `help_resources/{id}`

主要欄位：`name`、`phone`、`hours`、`scope`（campus／national）、`order`、`isActive`

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 聊天室 Sheet、危機協議 prompt | `get`（where isActive == true，client 端依 order 排序）；失敗退回內建清單 | **所有人** | `HelpResourceRepository.fetchActive` |
| 後台列表 | `onSnapshot`（orderBy order） | 所有人 | `admin/index.html` |
| 後台新增／編輯／上下架／排序／刪除 | `WriteBatch`（含一筆 `admin_logs`） | 管理員 | `admin/index.html` |

### 2.10a 匿名使用統計 `daily_stats/{yyyy-MM-dd}`

主要欄位（全部是整數計數器）：`summaries`、`checkins`、`newUsers`、`activeUsers`、`crisisAlerts`、`mood_normal`／`mood_happy`／`mood_sad`／`mood_angry`。文件 ID 為台北時間的日期。

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 統整、打卡、新註冊、每日首次登入、偵測到危機字眼時累加 | `set(merge)` + `FieldValue.increment(1)`（背景送出，失敗不影響功能） | 登入者；每次只能把 1～3 個計數器各 +1，不可寫其他欄位 | `UsageStatsRepository.record` |
| 後台總覽 | `onSnapshot`（where `__name__` ≥ 起始日，orderBy `__name__`） | **只有管理員** | `admin/index.html` |

### 2.10b 後台操作紀錄 `admin_logs/{autoId}`

主要欄位：`action`（create／update／delete／toggle／reorder）、`collection`、`docId`、`by`（必須等於登入者 email）、`at`（必須是伺服器時間）、`detail?`（≤ 300 字）

| 操作 | 動作 | 權限 | 位置 |
|------|------|------|------|
| 每次修改目錄時一併寫入 | `WriteBatch.set`（與修改同一批次） | 管理員；**只能新增，不可修改或刪除** | `admin/index.html` |
| 後台「操作紀錄」分頁 | `onSnapshot`（orderBy at desc, limit 50） | 只有管理員 | `admin/index.html` |

### 2.11 非 Firestore 的後端呼叫

| 操作 | 服務 | 權限 | 位置 |
|------|------|------|------|
| 註冊／登入／登出 | Firebase Auth（Email、Google、Apple） | 公開 | `AuthService` |
| 聊天回覆 | Firebase AI Logic → `gemini-2.5-flash`（失敗退回 `gemini-2.5-flash-lite`） | App Check | `GeminiChatService` |
| 統整報告 + 心情偵測 | Firebase AI Logic → `gemini-2.5-flash`（結構化輸出） | App Check | `GeminiSummarizeService` |
| 設定管理員 | Admin SDK `setCustomUserClaims` | 服務帳戶 | `firebase/scripts/set-admin.mjs` |

---

## 3. 交易與批次寫入

### 3.1 統整完成：單一 WriteBatch（全部成功或全部失敗）

```
batch.set   users/{uid}/chat_history/{sessionId}   { savedAt, summary, messageCount, mood }
batch.set   users/{uid}/mood_logs/{autoId}          { mood, source: "summary", sessionId, createdAt }
batch.set   users/{uid}/island/state (merge)        { xp: increment(50), sessionCount: increment(1),
                                                      stage: "hatched", mood, updatedAt }
batch.commit()
```

清除 `messages` 是之後獨立的步驟。batch 失敗時不刪訊息，使用者可以重試。

### 3.2 領取任務獎勵：runTransaction

```
transaction.get  task_definitions/{taskId}           → isActive、rewardXP
transaction.get  users/{uid}/task_progress/{id}      → completed、claimed
transaction.get  users/{uid}/island/state            → xp
若 !isActive        → 失敗（任務已停用）
若 !completed       → 失敗（尚未完成）
若 claimed          → 失敗（已領取）
transaction.update  task_progress  { claimed: true, claimedAt }
transaction.update  island/state   { xp: xp + min(rewardXP, 100), updatedAt }
```

兩台裝置同時按「領取」時，Firestore 會讓其中一筆 transaction 重試；重試時讀到 `claimed == true` 就會失敗，XP 不會重複發放。按鈕在領取中為 disabled。

---

## 4. 錯誤碼對應

Firestore SDK 回傳 gRPC 狀態碼；REST API 會回傳對應的 HTTP 狀態碼。

| Firestore 錯誤碼 | HTTP | 在 Come Talk 中的情境 | App 處理 |
|------------------|------|------------------------|----------|
| `OK` | 200 | 成功 | — |
| `INVALID_ARGUMENT` | 400 | 欄位型別錯誤、文件超過 1 MiB | 顯示錯誤訊息 |
| `FAILED_PRECONDITION` | 400 | **缺少複合索引**（例如尚未部署 mood + savedAt 索引就使用心情篩選） | 顯示錯誤；需部署 `firestore.indexes.json` |
| `OUT_OF_RANGE` | 400 | 分頁游標超出範圍 | 重新載入第一頁 |
| `UNAUTHENTICATED` | 401 | `Authorization` 標頭的值無法解析成 JWT（格式錯誤） | 導回登入畫面 |
| `PERMISSION_DENIED` | 403 | **未登入**（沒帶 Token）或 Token 簽章無效（偽造／竄改）卻讀取受保護資料 | 導回登入畫面 |
| `PERMISSION_DENIED` | 403 | **已登入但無權限**：讀別人的報告、一般使用者寫 `task_definitions`、age = -1、xp 一次 +150、修改已建立的報告 | 顯示「權限不足」；後台提示確認 admin claim |
| `NOT_FOUND` | 404 | `update` 不存在的文件（例如後台調整一筆剛被刪除的任務） | 顯示錯誤；列表由 onSnapshot 自動更新 |
| `ALREADY_EXISTS` | 409 | 以 REST `createDocument` 建立已存在的文件 ID | App 用 `set`（upsert），不會發生 |
| `ABORTED` | 409 | Transaction 衝突（兩台裝置同時領取） | SDK 自動重試，最多 5 次 |
| `RESOURCE_EXHAUSTED` | 429 | 超過配額或寫入頻率限制 | 顯示「請稍後再試」 |
| `CANCELLED` | 499 | 使用者離開畫面，請求被取消 | 忽略 |
| `UNKNOWN`／`INTERNAL`／`DATA_LOSS` | 500 | 伺服器內部錯誤 | 顯示錯誤訊息 |
| `UNIMPLEMENTED` | 501 | 模擬器不支援的功能（例如 Query Explain） | 改連正式專案 |
| `UNAVAILABLE` | 503 | 網路中斷或服務暫時無法使用 | SDK 離線快取；統整失敗時保留訊息 |
| `DEADLINE_EXCEEDED` | 504 | 請求逾時 | 顯示錯誤訊息，可重試 |

> 401／403 的實際行為已在正式專案實測（見 `04_查詢優化與安全防禦驗證報告.pdf` §3.2 表 3-3）：格式錯誤的 Token 回 **401 UNAUTHENTICATED**；未帶 Token、未簽章或簽章被竄改的 JWT 都由 Security Rules 拒絕，回 **403 PERMISSION_DENIED**。兩種情況都拿不到任何資料。
>
> 關於 **201**：Firestore REST API 建立文件成功時回 **200 OK**（回應本文就是新文件），不會回 201，所以本文件沒有 201 範例。

App 自訂的錯誤（不是 Firestore 錯誤碼）：

| 錯誤 | 情境 |
|------|------|
| `ChatHistoryRepositoryError.notConfigured` | Firebase 尚未初始化 |
| `TaskClaimError.notActive / notCompleted / alreadyClaimed` | 領取 transaction 內的業務檢查失敗 |
| `GeminiSummarizeError.insufficientContent` | 少於 2 則訊息就按統整 |

---

## 5. REST 範例：送出訊息

App 實際上用 SDK 呼叫 `ChatMessageRepository.saveMessage`；以下是同一個動作改用 Firestore REST API 的寫法。

### 請求

```http
POST https://firestore.googleapis.com/v1/projects/<FIREBASE_PROJECT_ID>/databases/(default)/documents/users/<UID>/messages?documentId=6F1C2B3A-8D4E-4F5A-9B6C-7D8E9F0A1B2C
Authorization: Bearer <FIREBASE_ID_TOKEN>
X-Firebase-AppCheck: <APP_CHECK_TOKEN>
Content-Type: application/json

{
  "fields": {
    "id":        { "stringValue": "6F1C2B3A-8D4E-4F5A-9B6C-7D8E9F0A1B2C" },
    "text":      { "stringValue": "最近報告好多，覺得有點喘不過氣" },
    "sender":    { "stringValue": "user" },
    "createdAt": { "timestampValue": "2026-11-28T08:30:00Z" }
  }
}
```

| 參數 | 說明 |
|------|------|
| `<FIREBASE_PROJECT_ID>` | Firebase 專案 ID |
| `<UID>` | 登入者的 Firebase Auth UID；必須和 ID Token 的 `sub` 相同 |
| `documentId` | 訊息 UUID（與 `fields.id` 相同） |
| `Authorization` | Firebase Auth ID Token（`currentUser.getIDToken()`） |
| `X-Firebase-AppCheck` | App Check token（專案有強制執行 App Check 時才需要） |

伺服器端會套用的 Rules：

```
allow create: if request.auth.uid == uid
  && data().text is string && data().text.size() <= 2000
  && data().sender in ['user', 'assistant']
  && data().createdAt is timestamp;
```

### 成功回應 `200 OK`

```json
{
  "name": "projects/<FIREBASE_PROJECT_ID>/databases/(default)/documents/users/<UID>/messages/6F1C2B3A-8D4E-4F5A-9B6C-7D8E9F0A1B2C",
  "fields": {
    "id":        { "stringValue": "6F1C2B3A-8D4E-4F5A-9B6C-7D8E9F0A1B2C" },
    "text":      { "stringValue": "最近報告好多，覺得有點喘不過氣" },
    "sender":    { "stringValue": "user" },
    "createdAt": { "timestampValue": "2026-11-28T08:30:00Z" }
  },
  "createTime": "2026-11-28T08:30:00.412345Z",
  "updateTime": "2026-11-28T08:30:00.412345Z"
}
```

### 失敗回應

`403 PERMISSION_DENIED`：寫入別人的 `<UID>`，或 `text` 超過 2000 字、`sender` 不是 user／assistant

```json
{
  "error": {
    "code": 403,
    "message": "Missing or insufficient permissions.",
    "status": "PERMISSION_DENIED"
  }
}
```

`401 UNAUTHENTICATED`：`Authorization` 的值無法解析成 JWT（例如格式錯誤的字串）

```json
{
  "error": {
    "code": 401,
    "message": "Request had invalid authentication credentials.",
    "status": "UNAUTHENTICATED"
  }
}
```

`400 FAILED_PRECONDITION`：查詢需要的複合索引不存在（例如依 `mood` 篩選卻改用 `messageCount` 排序；04 報告 §2.8 實測 C7）

```json
{
  "error": {
    "code": 400,
    "message": "The query requires an index. You can create it here: https://console.firebase.google.com/...",
    "status": "FAILED_PRECONDITION"
  }
}
```

`404 NOT_FOUND`：讀取或 `update` 不存在的文件（例如後台調整一筆剛被刪除的任務；04 報告 §3.2 實測 C3）

```json
{
  "error": {
    "code": 404,
    "message": "Document \"projects/<FIREBASE_PROJECT_ID>/databases/(default)/documents/task_definitions/<TASK_ID>\" not found.",
    "status": "NOT_FOUND"
  }
}
```

`409 ALREADY_EXISTS`：同一個 `documentId` 已存在（REST `createDocument` 不會覆寫）

```json
{
  "error": {
    "code": 409,
    "message": "Document already exists: projects/<FIREBASE_PROJECT_ID>/databases/(default)/documents/users/<UID>/messages/6F1C2B3A-8D4E-4F5A-9B6C-7D8E9F0A1B2C",
    "status": "ALREADY_EXISTS"
  }
}
```

### 其他動作的 REST 對應（參考）

| SDK 動作 | REST |
|----------|------|
| `getDocument` | `GET  .../documents/{path}` |
| `setData`（覆寫） | `PATCH .../documents/{path}` |
| `updateData` | `PATCH .../documents/{path}?updateMask.fieldPaths=...` |
| `delete` | `DELETE .../documents/{path}` |
| 查詢（where／orderBy／limit／startAfter） | `POST .../documents/{parent}:runQuery` |
| `count()` 聚合 | `POST .../documents/{parent}:runAggregationQuery` |
| `WriteBatch.commit` | `POST .../documents:commit` |
| `runTransaction` | `POST .../documents:beginTransaction` → 讀取帶 `transaction` → `:commit` |
| `onSnapshot` | `POST .../documents:listen`（串流） |
