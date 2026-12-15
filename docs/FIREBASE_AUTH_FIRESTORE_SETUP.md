# Firebase Auth 與 Firestore 設定（come-talk）

## Console 一次性設定

1. [Authentication → Sign-in method](https://console.firebase.google.com/project/come-talk/authentication/providers)
   - 啟用 **Email/Password**
   - 啟用 **Google**（需設定 Support email）
   - 啟用 **Apple**（需 Apple Developer Team ID）
2. [Firestore Database](https://console.firebase.google.com/project/come-talk/firestore)
   - 建立資料庫（建議 Production mode，並部署本 repo 的 rules）
3. 確認 iOS App Bundle ID：`com.william.Come-Talk`
4. 重新下載 [`GoogleService-Info.plist`](../Come_Talk/Cloud/Config/GoogleService-Info.plist)，確認包含 `CLIENT_ID` 與 `REVERSED_CLIENT_ID`
5. 不用手動設定 URL Scheme：建置時「Register Google URL Scheme」腳本會把 `REVERSED_CLIENT_ID` 寫進產出的 Info.plist（值不進 Git）

## Xcode 設定

1. Target → Signing & Capabilities → 確認已啟用 **Sign in with Apple**（[`Come_Talk.entitlements`](../Come_Talk/Come_Talk.entitlements)）
2. SPM 依賴：`GoogleSignIn-iOS`、`SDWebImageSwiftUI`（見 `project.pbxproj`）
3. Build Phases 最後一步是「Register Google URL Scheme」，負責註冊 Google 登入 callback 的 URL Scheme；它會改寫產出的 Info.plist，所以這個 target 關閉了 User Script Sandboxing
4. App 啟動時 `FirebaseBootstrap` 會用 `CLIENT_ID` 設定 Google 登入；URL Scheme 沒註冊時不會啟用，按 Google 按鈕只會顯示提示、不會閃退

## 部署 Security Rules 與索引

Firebase 設定集中在專案根目錄的 `firebase/`：

```bash
cd firebase
npm install
npx firebase login
npx firebase deploy --only firestore:rules,firestore:indexes
```

- 規則檔：[`firebase/firestore.rules`](../firebase/firestore.rules) — 使用者資料僅本人可存取；全域目錄（`decoration_catalog`、`task_definitions`、`help_resources`）只有 custom claim `admin == true` 可寫。
- 索引檔：[`firebase/firestore.indexes.json`](../firebase/firestore.indexes.json) — `chat_history`（mood ↑, savedAt ↓）、`task_definitions`（isActive ↑, order ↑）。
- 規則測試：`npm run test:rules`（自動啟動模擬器）。

## 資料結構

```
users/{uid}
  email, displayName?, age?, gender?, reasonForUse?, photoURL?, authProvider?, createdAt, updatedAt
  gender 值：male | female | other | preferNotToSay
  authProvider 值：email | google | apple

users/{uid}/messages/{messageId}（揮發性暫存）
  id, text, sender, createdAt, quickReplies?
  僅在當次聊天進行中保留；未按「統整分析」離開或統整完成後會刪除

users/{uid}/chat_history/{sessionId}（統整報告）
  savedAt, summary, messageCount?
  舊版文件可能仍含 messages[]（App 會以相容模式顯示）
```

## App 驗證流程

1. 啟動 App → 未登入顯示登入／註冊（Email、Google、Apple）
2. Email 註冊 → Firestore 出現完整 `users/{uid}` profile
3. Google / Apple 首次登入 → 導向 **Profile 補完**（年紀、性別、暱稱、使用原因）→ 進入主畫面
4. Email 登入 → 進入主畫面（profile 已完整者）
5. 聊天送訊 → `users/{uid}/messages` 暫存 user / assistant 訊息，並透過 `addSnapshotListener` 即時同步
6. 按 **統整分析** → Gemini 產生列點報告 → 寫入 `chat_history` → 清除 `messages` → 顯示報告 Sheet → 關閉後離開聊天
7. 按 **X** 或手勢關閉聊天（未統整）→ 刪除 `messages`，不寫入 `chat_history`
8. 底部「歷史」分頁 → 列出 `savedAt` 與摘要預覽；點擊可查看完整報告
9. 再次開啟聊天 → 空白聊天室；~~Gemini 注入最近 2 份 `chat_history` 摘要作為跨 session 上下文~~ **（目前關閉：`ChatViewModel.sendRemoteHistoryToGemini = false`）**
10. Profile → 顯示頭像（OAuth 帳號）與登出

## 手動測試清單

### 帳號與基礎

- [ ] Email 登入／註冊流程正常
- [ ] Google 登入 → Profile 補完 → 主畫面
- [ ] Apple 登入 → Profile 補完 → 主畫面
- [ ] 關閉 App 重開仍維持登入（Session 持久化）

### 揮發性聊天（messages）

- [ ] 新開聊天 → UI 空白；Firestore `messages` 為空
- [ ] 對話數輪 → `messages` 有暫存；Gemini 回覆正常
- [ ] 按 X 關閉（未統整）→ `messages` 子集合清空；再開仍空白
- [ ] 手勢下滑關閉 fullScreenCover → 同上，`messages` 被清除

### 統整分析（chat_history）

- [ ] 對話後按「統整分析」→ 產生列點報告 → `chat_history` 有 `summary` + `savedAt`
- [ ] 統整後 `messages` 清空；報告 Sheet 顯示；按「完成」關閉聊天室
- [ ] 歷史分頁點該時間 → 顯示相同報告內容
- [ ] 統整超過 50 次 → 島嶼等級持續成長（`historyCount` 改用 count 聚合查詢）
- [ ] 統整失敗（例如斷網）→ 不寫入 history、不刪 messages、顯示錯誤 banner
- [ ] 少於 2 則訊息按統整 → 顯示「對話內容不足」提示

### 跨 session 上下文

- [ ] ~~已有 2 份以上統整報告後新開聊天 → AI 回覆能呼應過往摘要（不重複深問已統整主題）~~ **目前關閉**（`sendRemoteHistoryToGemini = false`，開啟後才需測試）

### 其他

- [ ] 同一帳號兩台裝置：A 送訊後 B 聊天視窗自動更新（揮發暫存；監聽不受 `sendRemoteHistoryToGemini` 影響）
- [ ] 新訊息出現時聊天列表自動捲至底部
- [ ] Google 帳號頭像顯示於 Profile 與 user 訊息氣泡
- [ ] 舊版 `chat_history`（含 `messages`）仍可點開並顯示相容提示

## App Check（開發期）

若 Firestore 回傳權限錯誤，請在 Debug build 主控台找到 App Check debug token，於 [App Check Console](https://console.firebase.google.com/project/come-talk/appcheck) 註冊。
