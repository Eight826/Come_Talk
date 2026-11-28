// 共用：初始化 firebase-admin
// 認證順序：
//   1. 模擬器（FIRESTORE_EMULATOR_HOST 有設定）→ 不需金鑰
//   2. GOOGLE_APPLICATION_CREDENTIALS 指向的服務帳戶金鑰
//   3. firebase/serviceAccountKey.json（已列入 .gitignore，切勿 commit）

import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import { initializeApp, applicationDefault, cert } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const here = dirname(fileURLToPath(import.meta.url));
export const firebaseDir = resolve(here, '..');

export function initAdmin() {
  const projectId = process.env.GCLOUD_PROJECT || process.env.FIREBASE_PROJECT_ID;

  if (process.env.FIRESTORE_EMULATOR_HOST) {
    initializeApp({ projectId: projectId || 'demo-come-talk' });
    console.log(`[admin] 使用模擬器：${process.env.FIRESTORE_EMULATOR_HOST}`);
  } else if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    initializeApp({ credential: applicationDefault(), projectId });
    console.log('[admin] 使用 GOOGLE_APPLICATION_CREDENTIALS');
  } else {
    const keyPath = resolve(firebaseDir, 'serviceAccountKey.json');
    if (!existsSync(keyPath)) {
      console.error(
        '找不到服務帳戶金鑰。請設定 GOOGLE_APPLICATION_CREDENTIALS，' +
          '或把金鑰放在 firebase/serviceAccountKey.json（勿 commit）。',
      );
      process.exit(1);
    }
    initializeApp({ credential: cert(keyPath), projectId });
    console.log('[admin] 使用 firebase/serviceAccountKey.json');
  }

  return { auth: getAuth(), db: getFirestore() };
}

/** 解析 --name value 形式的參數 */
export function parseArgs(argv = process.argv.slice(2)) {
  const args = { _: [] };
  for (let i = 0; i < argv.length; i += 1) {
    const token = argv[i];
    if (token.startsWith('--')) {
      const key = token.slice(2);
      const next = argv[i + 1];
      if (next === undefined || next.startsWith('--')) {
        args[key] = true;
      } else {
        args[key] = next;
        i += 1;
      }
    } else {
      args._.push(token);
    }
  }
  return args;
}
