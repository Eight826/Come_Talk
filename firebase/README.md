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
| `admin/index.html` | 網頁管理後台（任務、裝飾、求助資源） |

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
npm run set-admin -- <ADMIN_EMAIL>

# Query Explain（需連正式專案）
npm run explain -- --email demo@cometalk.test --mood sad

# 管理後台（http://localhost:5050；本機模擬器加 ?emulator=1）
npm run admin:serve
```

### 服務帳戶金鑰

`seed`、`set-admin`、`explain` 使用 firebase-admin，需要以下其一：

- 環境變數 `GOOGLE_APPLICATION_CREDENTIALS=<金鑰路徑>`
- 把金鑰存成 `firebase/serviceAccountKey.json`（已在 `.gitignore`，**切勿 commit**）

## 資料結構

完整欄位與權限見 [`docs/api_doc.md`](../docs/api_doc.md) 與 [`docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md)。
