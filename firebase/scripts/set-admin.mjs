// 替指定 email 的帳號加上 custom claim admin: true
// 用法（在 firebase/ 目錄）：
//   npm run set-admin -- <ADMIN_EMAIL>
//   npm run set-admin -- <ADMIN_EMAIL> --revoke   # 移除管理員
// 注意：使用者需重新登入（或強制刷新 ID token）後 claim 才會生效。

import { initAdmin, parseArgs } from './_admin.mjs';

async function main() {
  const args = parseArgs();
  const email = args._[0];
  if (!email) {
    console.error('用法：npm run set-admin -- <ADMIN_EMAIL> [--revoke]');
    process.exit(1);
  }

  const { auth } = initAdmin();
  const user = await auth.getUserByEmail(email);
  const claims = { ...(user.customClaims ?? {}) };

  if (args.revoke) {
    delete claims.admin;
  } else {
    claims.admin = true;
  }

  await auth.setCustomUserClaims(user.uid, claims);
  console.log(
    `✓ ${email}（uid: ${user.uid}）${args.revoke ? '已移除' : '已加上'} admin claim。` +
      '請該帳號重新登入後生效。',
  );
}

main().catch((error) => {
  console.error('設定失敗：', error.message ?? error);
  process.exit(1);
});
