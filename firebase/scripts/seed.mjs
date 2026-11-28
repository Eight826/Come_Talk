// 匯入種子資料
//   1. seed/seed.json 的三個全域目錄：decoration_catalog、task_definitions、help_resources
//   2. 建立示範帳號 demo@cometalk.test（密碼讀環境變數 DEMO_PASSWORD），個人資料填完整
//   3. 產生 60 份不同心情的示範統整報告（含 mood_logs 與 island/state）
//
// 用法（在 firebase/ 目錄）：
//   DEMO_PASSWORD='<DEMO_PASSWORD>' npm run seed            # 正式專案（需服務帳戶金鑰）
//   DEMO_PASSWORD='<DEMO_PASSWORD>' npm run seed:emulator   # 本機模擬器
//   參數：--skip-demo 只匯入全域目錄

import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { initAdmin, parseArgs, firebaseDir } from './_admin.mjs';

const DEMO_EMAIL = 'demo@cometalk.test';
const DEMO_REPORT_COUNT = 60;
const XP_PER_SESSION = 50;
const MOODS = ['normal', 'happy', 'sad', 'angry'];

const SUMMARY_TEMPLATES = {
  happy: [
    '• 今天分享了報告順利完成的喜悅\n• 感受到同學的支持，覺得被肯定\n• 想把這份動力延續到期末',
    '• 和朋友出遊後心情放鬆\n• 察覺自己需要定期安排休息\n• 計畫每週留一個晚上給自己',
  ],
  normal: [
    '• 回顧了這週的課業安排\n• 情緒大致平穩，偶有疲倦\n• 打算調整睡眠時間',
    '• 聊到社團與課業的時間分配\n• 目前還能應付，但想更有效率\n• 會試著列出優先順序',
  ],
  sad: [
    '• 提到和家人溝通不順而感到失落\n• 覺得自己的努力沒有被看見\n• 願意下次先表達自己的感受',
    '• 期中成績不如預期，感到沮喪\n• 擔心跟不上進度\n• 考慮找助教或同學討論',
  ],
  angry: [
    '• 分組作業中組員沒有分擔，感到生氣\n• 釐清了自己在意的是公平\n• 想好要和組員溝通的說法',
    '• 被臨時改時間的安排打亂，覺得煩躁\n• 察覺自己需要更多掌控感\n• 會先處理能掌握的部分',
  ],
};

function readSeed() {
  const path = resolve(firebaseDir, 'seed/seed.json');
  return JSON.parse(readFileSync(path, 'utf8'));
}

async function importCatalogs(db, seed) {
  const batch = db.batch();
  let count = 0;
  for (const collectionName of ['decoration_catalog', 'task_definitions', 'help_resources']) {
    const entries = Object.entries(seed[collectionName] ?? {});
    for (const [id, data] of entries) {
      batch.set(db.collection(collectionName).doc(id), data);
      count += 1;
    }
    console.log(`  ${collectionName}: ${entries.length} 筆`);
  }
  await batch.commit();
  console.log(`✓ 全域目錄匯入完成（共 ${count} 筆）`);
}

async function ensureDemoUser(auth) {
  const password = process.env.DEMO_PASSWORD;
  if (!password || password.length < 6) {
    console.error('請以環境變數 DEMO_PASSWORD 提供示範帳號密碼（至少 6 碼）。');
    process.exit(1);
  }

  try {
    const existing = await auth.getUserByEmail(DEMO_EMAIL);
    await auth.updateUser(existing.uid, { password, displayName: '示範同學', emailVerified: true });
    console.log(`✓ 示範帳號已存在，已更新密碼（uid: ${existing.uid}）`);
    return existing.uid;
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
    const created = await auth.createUser({
      email: DEMO_EMAIL,
      password,
      displayName: '示範同學',
      emailVerified: true,
    });
    console.log(`✓ 已建立示範帳號（uid: ${created.uid}）`);
    return created.uid;
  }
}

/** 決定性的偽隨機（每次執行結果一致） */
function pseudoRandom(seed) {
  const x = Math.sin(seed * 9301 + 49297) * 233280;
  return x - Math.floor(x);
}

async function seedDemoData(db, uid) {
  const userRef = db.collection('users').doc(uid);
  const now = new Date();

  const batch = db.batch();

  // 個人資料（完整）
  batch.set(userRef, {
    email: DEMO_EMAIL,
    displayName: '示範同學',
    age: 20,
    gender: 'preferNotToSay',
    reasonForUse: 'counselingNeed',
    authProvider: 'email',
    createdAt: Timestamp.fromDate(new Date(now.getTime() - 90 * 86400000)),
    updatedAt: Timestamp.now(),
  });

  // 60 份報告：每天一份往回推，心情依偽隨機分布
  const moodCounts = Object.fromEntries(MOODS.map((m) => [m, 0]));
  let latestMood = 'normal';
  for (let i = 0; i < DEMO_REPORT_COUNT; i += 1) {
    const mood = MOODS[Math.floor(pseudoRandom(i + 1) * MOODS.length)];
    moodCounts[mood] += 1;
    if (i === 0) latestMood = mood;

    const savedAt = new Date(now.getTime() - i * 86400000 - Math.floor(pseudoRandom(i + 100) * 3600000));
    const templates = SUMMARY_TEMPLATES[mood];
    const summary = templates[i % templates.length];
    const sessionId = `demo-session-${String(i + 1).padStart(2, '0')}`;

    batch.set(userRef.collection('chat_history').doc(sessionId), {
      savedAt: Timestamp.fromDate(savedAt),
      summary,
      messageCount: 6 + Math.floor(pseudoRandom(i + 200) * 15),
      mood,
    });
    batch.set(userRef.collection('mood_logs').doc(`demo-mood-${String(i + 1).padStart(2, '0')}`), {
      mood,
      source: 'summary',
      sessionId,
      createdAt: Timestamp.fromDate(savedAt),
    });
  }

  // 島嶼狀態（admin SDK 不受 +100 規則限制）
  batch.set(userRef.collection('island').doc('state'), {
    xp: DEMO_REPORT_COUNT * XP_PER_SESSION,
    sessionCount: DEMO_REPORT_COUNT,
    stage: 'hatched',
    mood: latestMood,
    updatedAt: FieldValue.serverTimestamp(),
  });

  await batch.commit();
  console.log(`✓ 已產生 ${DEMO_REPORT_COUNT} 份示範報告`, moodCounts);
}

async function main() {
  const args = parseArgs();
  const { auth, db } = initAdmin();
  const seed = readSeed();

  await importCatalogs(db, seed);

  if (args['skip-demo']) {
    console.log('已略過示範帳號（--skip-demo）');
    return;
  }

  const uid = await ensureDemoUser(auth);
  await seedDemoData(db, uid);
  console.log(`完成。示範帳號：${DEMO_EMAIL}（密碼：環境變數 DEMO_PASSWORD）`);
}

main().catch((error) => {
  console.error('匯入失敗：', error);
  process.exit(1);
});
