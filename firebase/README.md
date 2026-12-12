# firebase/ — Come Talk 後端（BaaS）

Come Talk 沒有自建 API 伺服器：App 直接以 Firebase SDK 存取 Firestore，權限由 Security Rules 把關。
這個資料夾放所有後端設定、測試與管理工具，不納入 Xcode target。

| 檔案 | 用途 |
|------|------|
| `firebase.json` / `.firebaserc` | Firebase CLI 設定（rules、indexes、emulators） |
| `firestore.rules` | Security Rules |
| `firestore.indexes.json` | 複合索引 |
| `tests/rules.test.mjs` | 規則測試（`@firebase/rules-unit-testing` + mocha） |
| `scripts/seed.mjs` | 匯入 `seed/seed.json` 三個全域目錄、建立示範帳號與 60 份示範報告 |
| `scripts/set-admin.mjs` | 替指定 email 加上 `admin: true` custom claim |
| `scripts/explain.mjs` | 對「依心情篩選」與統整次數查詢跑 Query Explain |
| `admin/index.html` | 網頁管理後台（總覽統計、任務、裝飾、求助資源、操作紀錄）；部署到 Firebase Hosting：`npx firebase deploy --only hosting`；繳交壓縮檔中放在 `05_frontend_app/admin_web/` |

## 常用指令（在 `firebase/` 目錄）

```bash
npm install

# 規則測試（自動啟動 Firestore 模擬器）
npm run test:rules

# 部署 rules 與索引
npx firebase deploy --only firestore:rules,firestore:indexes

# 種子資料（正式專案需服務帳戶金鑰；或用 seed:emulator 連本機模擬器）
DEMO_PASSWORD='<DEMO_PASSWORD>' npm run seed

# 設定管理員
ADMIN_PASSWORD='<ADMIN_PASSWORD>' npm run set-admin -- admin@cometalk.test

# Query Explain（需連正式專案）
npm run explain -- --email demo@cometalk.test --mood sad

# 管理後台（http://localhost:5050；本機模擬器加 ?emulator=1）
npm run admin:serve
```

### 服務帳戶金鑰

`seed`、`set-admin`、`explain` 使用 firebase-admin，需要以下其一：

- 環境變數 `GOOGLE_APPLICATION_CREDENTIALS=<金鑰路徑>`
- 把金鑰存成 `firebase/serviceAccountKey.json`（已在 `.gitignore`，**切勿 commit**）

## 與自建後端的對應（老師 06 要求）

本專案沒有 Spring Boot／Node.js 這類自建後端，下表說明老師在 06 列出的後端要求，在 BaaS 架構下由什麼負責。

| 老師列的後端要求 | 自建後端的常見作法 | Come Talk（Firebase BaaS）的對應 | 驗證 |
|------|------|------|------|
| 分層架構 | Controller／Service／Repository／Entity | App 端：View → ViewModel → Repository（`Cloud/Repositories/`）→ Firestore SDK。伺服器端沒有自寫的 Controller，權限檢查與欄位驗證由 Security Rules 在 Google 伺服器執行 | `docs/api_doc.md` §2 |
| JWT 驗證過濾器／中介軟體 | Spring Security Filter、Express middleware | Firebase Auth 簽發 RS256 簽章的 ID Token（效期 1 小時，由 SDK 自動更新）。每個請求都帶 Token，由 Google 端驗證簽章；Security Rules 再以 `request.auth.uid`、`request.auth.token.admin` 判斷身分與角色，沒有任何一條 `allow` 成立就拒絕 | 04 報告 §3.2：T01～T11、正式專案 C1～C3 |
| CORS 跨域設定 | `@CrossOrigin`、`WebMvcConfigurer` | 沒有自建的 API 網域，所以不需要設定 CORS：iOS App 用原生 SDK 連線，不受瀏覽器同源政策限制；網頁管理後台用 Firebase JS SDK 呼叫 Google 的 API 端點，跨域標頭由 Google 端提供。不論請求從哪個網域發出，能讀寫什麼仍由 Security Rules 決定 | 04 報告 §3.8、T07 |
| 交易鎖（防重複扣減／搶位） | `@Transactional` 搭配悲觀鎖或 `@Version` 樂觀鎖 | 領取任務 XP 用 `runTransaction`（`TaskRepository.claim`）：交易內先讀任務定義、進度與島嶼狀態再寫入，Firestore 以樂觀並行控制偵測衝突並自動重試（最多 5 次），重試時讀到 `claimed == true` 就失敗，XP 不會重複發放。統整完成用單一 `WriteBatch` 原子寫入三個集合。Security Rules 另外限制 `claimed` 不可回退、`xp` 每次最多 +100 | `docs/api_doc.md` §3；規則測試「任務進度」「島嶼狀態」群組 |

資料庫還原：`seed/seed.json`（種子資料）＋ `firestore.rules`（安全規則）＋ `firestore.indexes.json`（索引），以 `npm run seed` 與 `npx firebase deploy --only firestore` 還原。

## 資料結構

完整欄位與權限見 [`docs/api_doc.md`](../docs/api_doc.md) 與 [`docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md)。
