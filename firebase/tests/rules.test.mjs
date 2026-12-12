// Come Talk — Firestore Security Rules 測試
// 執行：cd firebase && npm run test:rules（會自動啟動 Firestore 模擬器）

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  addDoc,
  collection,
  serverTimestamp,
  Timestamp,
  increment,
  writeBatch,
  deleteDoc,
} from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const PROJECT_ID = 'demo-come-talk';

let testEnv;

const alice = () => testEnv.authenticatedContext('alice').firestore();
const bob = () => testEnv.authenticatedContext('bob').firestore();
const admin = () => testEnv.authenticatedContext('admin', { admin: true, email: 'admin@cometalk.test' }).firestore();
const guest = () => testEnv.unauthenticatedContext().firestore();

const validProfile = (overrides = {}) => ({
  email: 'alice@example.com',
  displayName: 'Alice',
  age: 20,
  gender: 'female',
  reasonForUse: 'counselingNeed',
  createdAt: Timestamp.now(),
  updatedAt: Timestamp.now(),
  ...overrides,
});

const validTask = (overrides = {}) => ({
  title: '今天完成一次統整',
  type: 'daily',
  rewardXP: 30,
  isActive: true,
  order: 1,
  metric: 'summary',
  goal: 1,
  ...overrides,
});

const islandState = (overrides = {}) => ({
  xp: 50,
  sessionCount: 1,
  stage: 'hatched',
  mood: 'happy',
  updatedAt: Timestamp.now(),
  ...overrides,
});

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(resolve(here, '../firestore.rules'), 'utf8'),
    },
  });
});

after(async () => {
  await testEnv?.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  // 以「關閉規則」的管理通道建立測試資料
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/alice'), validProfile());
    await setDoc(doc(db, 'users/bob'), validProfile({ email: 'bob@example.com', displayName: 'Bob' }));
    await setDoc(doc(db, 'users/bob/chat_history/s1'), {
      savedAt: Timestamp.now(),
      summary: 'Bob 的報告',
      mood: 'sad',
    });
    await setDoc(doc(db, 'users/alice/chat_history/s1'), {
      savedAt: Timestamp.now(),
      summary: 'Alice 的報告',
      mood: 'happy',
    });
    await setDoc(doc(db, 'users/alice/island/state'), islandState());
    await setDoc(doc(db, 'task_definitions/daily_summary'), validTask());
    await setDoc(doc(db, 'help_resources/national_1925'), {
      name: '全國安心專線',
      phone: '1925',
      hours: '24 小時免付費',
      scope: 'national',
      order: 1,
      isActive: true,
    });
  });
});

describe('使用者資料（users/{uid}）', () => {
  it('未登入讀取使用者資料 → 拒絕', async () => {
    await assertFails(getDoc(doc(guest(), 'users/alice')));
  });

  it('本人讀取自己的資料 → 允許', async () => {
    await assertSucceeds(getDoc(doc(alice(), 'users/alice')));
  });

  it('讀別人的資料 → 拒絕', async () => {
    await assertFails(getDoc(doc(alice(), 'users/bob')));
  });

  it('age = -1 → 拒絕', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice'), validProfile({ age: -1 })));
  });

  it('age = 12（低於下限）→ 拒絕；age = 20.5（非整數）→ 拒絕', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice'), validProfile({ age: 12 })));
    await assertFails(setDoc(doc(alice(), 'users/alice'), validProfile({ age: 20.5 })));
  });

  it('age = 20 → 允許', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice'), validProfile({ age: 20 })));
  });

  it('管理員也讀不到使用者資料', async () => {
    await assertFails(getDoc(doc(admin(), 'users/alice')));
    await assertFails(getDoc(doc(admin(), 'users/alice/chat_history/s1')));
  });
});

describe('統整報告（chat_history）', () => {
  it('讀別人的報告 → 拒絕', async () => {
    await assertFails(getDoc(doc(alice(), 'users/bob/chat_history/s1')));
  });

  it('讀自己的報告 → 允許', async () => {
    await assertSucceeds(getDoc(doc(alice(), 'users/alice/chat_history/s1')));
  });

  it('建立後不可修改', async () => {
    await assertFails(updateDoc(doc(alice(), 'users/alice/chat_history/s1'), { summary: '改掉' }));
  });

  it('mood 不在清單內 → 拒絕', async () => {
    await assertFails(
      setDoc(doc(alice(), 'users/alice/chat_history/s2'), {
        savedAt: Timestamp.now(),
        summary: 'x',
        mood: 'excited',
      }),
    );
  });
});

describe('訊息（messages）', () => {
  const message = (overrides = {}) => ({
    id: 'm1',
    text: '你好',
    sender: 'user',
    createdAt: Timestamp.now(),
    ...overrides,
  });

  it('正常訊息 → 允許', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/messages/m1'), message()));
  });

  it('text 超過 2000 字 → 拒絕', async () => {
    await assertFails(
      setDoc(doc(alice(), 'users/alice/messages/m1'), message({ text: 'a'.repeat(2001) })),
    );
  });

  it('sender 不是 user / assistant → 拒絕', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/messages/m1'), message({ sender: 'system' })));
  });
});

describe('任務定義（task_definitions）', () => {
  it('登入者可讀、未登入不可讀', async () => {
    await assertSucceeds(getDoc(doc(alice(), 'task_definitions/daily_summary')));
    await assertFails(getDoc(doc(guest(), 'task_definitions/daily_summary')));
  });

  it('一般使用者寫入 → 拒絕', async () => {
    await assertFails(setDoc(doc(alice(), 'task_definitions/new_task'), validTask()));
  });

  it('管理員寫入 → 允許', async () => {
    await assertSucceeds(setDoc(doc(admin(), 'task_definitions/new_task'), validTask()));
  });

  it('管理員寫入 rewardXP > 100 → 拒絕', async () => {
    await assertFails(setDoc(doc(admin(), 'task_definitions/new_task'), validTask({ rewardXP: 150 })));
  });
});

describe('求助資源（help_resources）', () => {
  it('未登入也可讀', async () => {
    await assertSucceeds(getDoc(doc(guest(), 'help_resources/national_1925')));
  });

  it('一般使用者不可寫，管理員可寫', async () => {
    const resource = { name: '測試', phone: '000', hours: '', scope: 'campus', order: 9, isActive: true };
    await assertFails(setDoc(doc(alice(), 'help_resources/test'), resource));
    await assertSucceeds(setDoc(doc(admin(), 'help_resources/test'), resource));
  });
});

describe('島嶼狀態（island/state）', () => {
  it('xp 增加 50 → 允許', async () => {
    await assertSucceeds(updateDoc(doc(alice(), 'users/alice/island/state'), { xp: 100 }));
  });

  it('xp 剛好增加 100（邊界）→ 允許', async () => {
    await assertSucceeds(updateDoc(doc(alice(), 'users/alice/island/state'), { xp: 150 }));
  });

  it('xp 一次增加超過 100 → 拒絕', async () => {
    await assertFails(updateDoc(doc(alice(), 'users/alice/island/state'), { xp: 151 }));
  });

  it('xp 減少 → 拒絕', async () => {
    await assertFails(updateDoc(doc(alice(), 'users/alice/island/state'), { xp: 10 }));
  });

  it('別人不能改我的島', async () => {
    await assertFails(updateDoc(doc(bob(), 'users/alice/island/state'), { xp: 60 }));
  });
});

describe('任務進度與心情紀錄', () => {
  it('建立已領取的進度 → 拒絕；未領取 → 允許', async () => {
    const ref = doc(alice(), 'users/alice/task_progress/daily_summary-2026-11-28');
    const base = { taskId: 'daily_summary', dateKey: '2026-11-28', progress: 1, completed: true };
    await assertFails(setDoc(ref, { ...base, claimed: true }));
    await assertSucceeds(setDoc(ref, { ...base, claimed: false }));
  });

  it('未領取時更新進度 → 允許', async () => {
    const ref = doc(alice(), 'users/alice/task_progress/daily_summary-2026-11-28');
    await assertSucceeds(setDoc(ref, { taskId: 'daily_summary', dateKey: '2026-11-28', progress: 0, completed: false, claimed: false }));
    await assertSucceeds(updateDoc(ref, { progress: 1, completed: true }));
  });

  it('已領取後不可改回未領取', async () => {
    const ref = doc(alice(), 'users/alice/task_progress/daily_summary-2026-11-28');
    const base = { taskId: 'daily_summary', dateKey: '2026-11-28', progress: 1, completed: true };
    await assertSucceeds(setDoc(ref, { ...base, claimed: false }));
    await assertSucceeds(updateDoc(ref, { claimed: true }));
    await assertFails(updateDoc(ref, { claimed: false }));
  });

  it('心情打卡只能新增，mood 需在清單內', async () => {
    const logs = collection(alice(), 'users/alice/mood_logs');
    await assertSucceeds(addDoc(logs, { mood: 'sad', source: 'checkin', createdAt: serverTimestamp() }));
    await assertFails(addDoc(logs, { mood: 'bored', source: 'checkin', createdAt: serverTimestamp() }));
    await assertSucceeds(addDoc(logs, { mood: 'happy', source: 'summary', sessionId: 's1', createdAt: serverTimestamp() }));
  });
});

describe('匿名使用統計（daily_stats）', () => {
  const day = (db, id = '2026-12-12') => doc(db, 'daily_stats', id);

  it('登入者可把計數器 +1（新建與累加）', async () => {
    await assertSucceeds(setDoc(day(alice()), { summaries: increment(1), mood_happy: increment(1) }, { merge: true }));
    await assertSucceeds(setDoc(day(bob()), { summaries: increment(1), mood_sad: increment(1) }, { merge: true }));
  });

  it('一次加超過 1、或寫入非計數欄位 → 拒絕', async () => {
    await assertFails(setDoc(day(alice()), { summaries: increment(5) }, { merge: true }));
    await assertFails(setDoc(day(alice()), { uid: 'alice' }, { merge: true }));
    await assertFails(setDoc(day(alice(), 'today'), { summaries: increment(1) }, { merge: true }));
  });

  it('未登入不可寫；只有管理員讀得到；誰都不能刪', async () => {
    await assertFails(setDoc(day(guest()), { summaries: increment(1) }, { merge: true }));
    await assertSucceeds(setDoc(day(alice()), { checkins: increment(1) }, { merge: true }));
    await assertFails(getDoc(day(alice())));
    await assertSucceeds(getDoc(day(admin())));
    await assertFails(deleteDoc(day(admin())));
  });
});

describe('後台操作紀錄（admin_logs）', () => {
  const log = (overrides = {}) => ({
    action: 'update',
    collection: 'task_definitions',
    docId: 'daily_summary',
    by: 'admin@cometalk.test',
    at: serverTimestamp(),
    ...overrides,
  });

  it('管理員可與修改同一個 batch 寫入紀錄', async () => {
    const db = admin();
    const batch = writeBatch(db);
    batch.set(doc(db, 'task_definitions', 'daily_summary'), validTask());
    batch.set(doc(collection(db, 'admin_logs')), log());
    await assertSucceeds(batch.commit());
  });

  it('冒用別人的 email、一般使用者寫入 → 拒絕', async () => {
    await assertFails(addDoc(collection(admin(), 'admin_logs'), log({ by: 'someone@else.test' })));
    await assertFails(addDoc(collection(alice(), 'admin_logs'), log()));
  });

  it('紀錄不能修改或刪除，一般使用者讀不到', async () => {
    const ref = doc(collection(admin(), 'admin_logs'));
    await assertSucceeds(setDoc(ref, log()));
    await assertFails(updateDoc(doc(admin(), 'admin_logs', ref.id), { detail: '竄改' }));
    await assertFails(deleteDoc(doc(admin(), 'admin_logs', ref.id)));
    await assertFails(getDoc(doc(alice(), 'admin_logs', ref.id)));
  });
});
