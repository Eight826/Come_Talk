#!/usr/bin/env bash
#
# 期末繳交打包：依老師 Mode B 規範產生
#   ComeTalk_期末專案.zip
#   ├─ 01_系統與資料庫設計規格書.pdf        ← deliverables/
#   ├─ 02_api_doc.md                        ← docs/api_doc.md
#   ├─ 03_db_seed_and_rules/                ← firebase/seed/seed.json、firestore.rules、firestore.indexes.json
#   ├─ 04_查詢優化與安全防禦驗證報告.pdf    ← deliverables/
#   ├─ 05_frontend_app/                     ← ios_app/（Come_Talk、Come_Talk.xcodeproj）、admin_web/
#   ├─ 06_backend_server/                   ← firebase/（不含 admin/，已移到 05）
#   ├─ 07_README.md                         ← README.md
#   └─ 08_期末成果發表簡報.pptx（+ .pdf）   ← deliverables/
#
# 只取已 commit 的檔案（git archive），所以 .gitignore 擋掉的金鑰、
# node_modules/、log、xcuserdata 不會進壓縮檔；最後再掃一次並檢查 < 50 MB。
#
# 用法：scripts/package.sh [tree-ish]   （預設 HEAD；可傳 tree 打包尚未 commit 的內容）

set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
ref="${1:-HEAD}"

name="ComeTalk_期末專案"
out="$PWD/dist/${name}.zip"
mkdir -p dist

if [[ "$ref" == HEAD && -n "$(git status --porcelain)" ]]; then
  echo "⚠️  有未 commit 的變更，這些變更「不會」被打包："
  git status --short
  echo
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
src="$work/src"
dst="$work/$name"
mkdir -p "$src" "$dst"
git archive "$ref" | tar -x -C "$src"

missing=()

# 從 deliverables/ 取組員產出的檔案；沒 commit 就記下來
take() {
  local file="$1" required="$2"
  if [[ -f "$src/deliverables/$file" ]]; then
    cp "$src/deliverables/$file" "$dst/$file"
  elif [[ "$required" == required ]]; then
    missing+=("deliverables/$file")
  fi
}

take "01_系統與資料庫設計規格書.pdf" required
cp "$src/docs/api_doc.md" "$dst/02_api_doc.md"

mkdir -p "$dst/03_db_seed_and_rules"
cp "$src/firebase/seed/seed.json" \
   "$src/firebase/firestore.rules" \
   "$src/firebase/firestore.indexes.json" "$dst/03_db_seed_and_rules/"

take "04_查詢優化與安全防禦驗證報告.pdf" required

mkdir -p "$dst/05_frontend_app/ios_app" "$dst/05_frontend_app/admin_web"
cp -R "$src/Come_Talk" "$src/Come_Talk.xcodeproj" "$dst/05_frontend_app/ios_app/"
cp -R "$src/firebase/admin/." "$dst/05_frontend_app/admin_web/"

cp -R "$src/firebase" "$dst/06_backend_server"
rm -rf "$dst/06_backend_server/admin"

cp "$src/README.md" "$dst/07_README.md"
# README 用相對路徑引用 docs/images/（Git 紀錄截圖、App 截圖），一起放進去才顯示得出來
mkdir -p "$dst/docs/images"
cp -R "$src/docs/images/." "$dst/docs/images/"

take "08_期末成果發表簡報.pptx" required
take "08_期末成果發表簡報.pdf" optional

# 打包（-X 不帶 macOS 額外屬性）
rm -f "$out"
(cd "$work" && zip -qrX "$out" "$name")

# 安全檢查：壓縮檔內不得出現以下檔案
forbidden='(^|/)(node_modules/|serviceAccountKey[^/]*\.json$|GoogleService-Info\.plist$|[^/]*\.log$|\.env($|\.)|xcuserdata/|\.DS_Store$|build/|DerivedData/)'
if hits=$(unzip -Z1 "$out" | grep -E "$forbidden" | grep -v '\.example$'); then
  echo "❌ 壓縮檔內含敏感或不該繳交的檔案，已刪除壓縮檔："
  echo "$hits"
  rm -f "$out"
  exit 1
fi

bytes=$(stat -f%z "$out")
if (( bytes >= 50 * 1024 * 1024 )); then
  echo "❌ 壓縮檔 $(du -h "$out" | cut -f1)，超過老師規定的 50 MB" >&2
  exit 1
fi

echo "📦 內容："
(cd "$work/$name" && find . -maxdepth 1 -mindepth 1 | sed 's|^\./|   |' | sort)
echo
if (( ${#missing[@]} > 0 )); then
  echo "⚠️  還缺以下檔案（放進 deliverables/ 並 commit 後再打包一次）："
  printf '   - %s\n' "${missing[@]}"
  echo
fi
count=$(unzip -Z1 "$out" | grep -vc '/$')
echo "✅ 已產生 dist/${name}.zip（$count 個檔案，$(du -h "$out" | cut -f1)），未包含金鑰、node_modules 與 log。"
echo "   壓縮檔只供檢查原始碼；可執行的 App 透過 TestFlight 發佈。"
