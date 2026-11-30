#!/usr/bin/env bash
#
# 期末繳交打包：只打包已 commit 的檔案（git archive），
# 所以 .gitignore 擋掉的 node_modules/、serviceAccountKey*.json、
# GoogleService-Info.plist、*.log、xcuserdata 等一律不會進壓縮檔。
# 打包後再掃一次壓縮檔內容，發現敏感檔就刪掉壓縮檔並失敗。
#
# 用法：scripts/package.sh [輸出檔名]   （預設 dist/Come_Talk_<日期>.zip）

set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

out="${1:-dist/Come_Talk_$(date +%Y%m%d).zip}"
mkdir -p "$(dirname "$out")"

if [[ -n "$(git status --porcelain)" ]]; then
  echo "⚠️  有未 commit 的變更，這些變更「不會」被打包："
  git status --short
  echo
fi

git archive --format=zip --prefix=Come_Talk/ -o "$out" HEAD

# 安全檢查：壓縮檔內不得出現以下檔案
forbidden='(^|/)(node_modules/|serviceAccountKey[^/]*\.json$|GoogleService-Info\.plist$|[^/]*-debug\.log$|\.env($|\.)|xcuserdata/|\.DS_Store$)'
if hits=$(unzip -Z1 "$out" | grep -E "$forbidden" | grep -v '\.example$'); then
  echo "❌ 壓縮檔內含敏感或不該繳交的檔案，已刪除 $out："
  echo "$hits"
  rm -f "$out"
  exit 1
fi

count=$(unzip -Z1 "$out" | grep -vc '/$')
size=$(du -h "$out" | cut -f1)
echo "✅ 已產生 $out（$count 個檔案，$size），未包含金鑰、node_modules 與 log。"
echo "   老師要執行 App 需自行放入 GoogleService-Info.plist（參考 Come_Talk/Cloud/Config/GoogleService-Info.plist.example）。"
