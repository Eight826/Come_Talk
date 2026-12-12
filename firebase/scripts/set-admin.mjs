// 替指定 email 的帳號加上 custom claim admin: true
// 用法（在 firebase/ 目錄）：
//   npm run set-admin -- <ADMIN_EMAIL>
//   npm run set-admin -- <ADMIN_EMAIL> --revoke   # 移除管理員
//   ADMIN_PASSWORD='<ADMIN_PASSWORD>' npm run set-admin -- <ADMIN_EMAIL>
//     # 帳號不存在時用這組密碼建立；已存在時改成這組密碼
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
  const password = process.env.ADMIN_PASSWORD;
  if (password !== undefined && password.length < 6) {
    console.error('ADMIN_PASSWORD 至少 6 碼。');
    process.exit(1);
  }

  let user;
  try {
    user = await auth.getUserByEmail(email);
    if (password) {
      user = await auth.updateUser(user.uid, { password, emailVerified: true });
      console.log(`✓ ${email} 已存在，已更新密碼`);
    }
  } catch (error) {
    if (error.code !== 'auth/user-not-found' || !password) {
      if (error.code === 'auth/user-not-found') {
        console.error(`找不到 ${email}。要建立新帳號請加上 ADMIN_PASSWORD 環境變數。`);
        process.exit(1);
      }
      throw error;
    }
    user = await auth.createUser({ email, password, displayName: '管理員', emailVerified: true });
    console.log(`✓ 已建立管理員帳號 ${email}`);
  }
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
