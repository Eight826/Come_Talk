# Firestore 規則與資料結構

## 部署 Security Rules

在 App 原始碼根目錄 `Come_Talk/Come_Talk/` 執行：

```bash
cd Come_Talk/Come_Talk
npx -y firebase-tools@latest login
npx -y firebase-tools@latest deploy --only firestore:rules
```

規則檔：[`firestore.rules`](firestore.rules) — 僅允許 `request.auth.uid == userId` 讀寫 `users/{uid}` 與其子集合 `messages`、`chat_history`。

> `firebase.json` 與 `.firebaserc` 位於 App 根目錄（`Come_Talk/Come_Talk/`），因 Firebase CLI 要求 rules 路徑不得超出 config 所在目錄。

## 資料結構

```
users/{uid}
  email, displayName?, age?, gender?, reasonForUse?, photoURL?, authProvider?, createdAt, updatedAt
  gender 值：male | female | other | preferNotToSay
  authProvider 值：email | google | apple

users/{uid}/messages/{messageId}（揮發性暫存）
  id, text, sender, createdAt, quickReplies?

users/{uid}/chat_history/{sessionId}（統整報告）
  savedAt, summary, messageCount?
```

完整設定與測試清單見 [`docs/FIREBASE_AUTH_FIRESTORE_SETUP.md`](../../../docs/FIREBASE_AUTH_FIRESTORE_SETUP.md)。
