# 繳交文件放這裡

打包腳本 `scripts/package.sh` 會從這個資料夾取下列檔案，放到壓縮檔根目錄。
**檔名要一字不差**，而且要 commit 進 repo 才會被打包（GitHub 網頁的 Add file → Upload files 也可以）。

| 檔名 | 負責 | 必要 |
|------|------|------|
| `01_系統與資料庫設計規格書.pdf` | William Lu（由 `docs/SPEC.md` 轉出） | ✅ |
| `04_查詢優化與安全防禦驗證報告.pdf` | 張哲維 | ✅ |
| `08_期末成果發表簡報.pptx` | William Lu | ✅ |
| `08_期末成果發表簡報.pdf` | William Lu（簡報備份） | 選用 |

其餘項目（02 API 文件、03 種子與規則、05 前端、06 後端、07 README）由腳本自動從 repo 取用，不用放這裡。

打包（需要 Mac 或任何有 bash／zip 的環境）：

```bash
scripts/package.sh 第3組
```

產出：`dist/第3組_ComeTalk_期末專案.zip`。檔案缺少時腳本會列出來。
