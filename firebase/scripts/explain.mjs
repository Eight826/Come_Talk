// 以 Query Explain 分析 App 使用的查詢，印出執行 metrics
//   1. 依心情篩選：users/{uid}/chat_history where mood == x orderBy savedAt desc limit 20
//      （使用複合索引 mood ASC / savedAt DESC）
//   2. 統整次數：count() 聚合 vs 舊寫法（下載最多 50 份文件再數）
//
// 用法（在 firebase/ 目錄，需連線正式專案；模擬器不支援 explain）：
//   npm run explain -- --email demo@cometalk.test --mood sad
//   npm run explain -- --uid <UID> --mood happy

import { initAdmin, parseArgs } from './_admin.mjs';

const MOODS = ['normal', 'happy', 'sad', 'angry'];

function formatDuration(duration) {
  if (!duration) return 'n/a';
  if (typeof duration === 'number') return `${duration} ms`;
  const seconds = Number(duration.seconds ?? 0);
  const nanos = Number(duration.nanoseconds ?? duration.nanos ?? 0);
  return `${(seconds * 1000 + nanos / 1e6).toFixed(2)} ms`;
}

function printMetrics(title, metrics) {
  console.log(`\n=== ${title} ===`);
  const plan = metrics.planSummary;
  console.log('使用索引 (indexesUsed):');
  for (const index of plan?.indexesUsed ?? []) {
    console.log('  -', JSON.stringify(index));
  }
  const stats = metrics.executionStats;
  if (stats) {
    console.log('回傳筆數 (resultsReturned):', stats.resultsReturned);
    console.log('讀取次數 (readOperations):', stats.readOperations);
    console.log('執行時間 (executionDuration):', formatDuration(stats.executionDuration));
    console.log('除錯統計 (debugStats):', JSON.stringify(stats.debugStats, null, 2));
  }
}

async function resolveUid(auth, args) {
  if (args.uid) return args.uid;
  if (args.email) return (await auth.getUserByEmail(args.email)).uid;
  console.error('請提供 --email <EMAIL> 或 --uid <UID>');
  process.exit(1);
}

async function main() {
  const args = parseArgs();
  const mood = args.mood ?? 'sad';
  if (!MOODS.includes(mood)) {
    console.error(`--mood 必須是 ${MOODS.join(' / ')}`);
    process.exit(1);
  }

  if (process.env.FIRESTORE_EMULATOR_HOST) {
    console.error('Firestore 模擬器不支援 Query Explain，請改連正式專案。');
    process.exit(1);
  }

  const { auth, db } = initAdmin();
  const uid = await resolveUid(auth, args);
  const history = db.collection('users').doc(uid).collection('chat_history');

  // 1. 依心情篩選（歷史頁第一頁）
  const moodQuery = history.where('mood', '==', mood).orderBy('savedAt', 'desc').limit(20);
  const moodResult = await moodQuery.explain({ analyze: true });
  printMetrics(`依心情篩選 mood == "${mood}"（每頁 20 筆）`, moodResult.metrics);

  // 2a. 統整次數：count 聚合（historyCount）
  const countResult = await history.count().explain({ analyze: true });
  printMetrics('統整次數：count() 聚合（historyCount）', countResult.metrics);
  console.log('count 結果:', countResult.snapshot?.data().count);

  // 2b. 舊寫法：下載最多 50 份文件（historyCountLegacy）
  const legacyResult = await history.orderBy('savedAt', 'desc').limit(50).explain({ analyze: true });
  printMetrics('統整次數：舊寫法下載 50 份（historyCountLegacy）', legacyResult.metrics);
  console.log('舊寫法數到:', legacyResult.snapshot?.size, '（上限 50）');
}

main().catch((error) => {
  console.error('Explain 失敗：', error.message ?? error);
  process.exit(1);
});
