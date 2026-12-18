---
name: client-handoff-package
description: 打包要交給客戶的原始碼：產出一份可以直接執行、但不含版本控制和部署設定的乾淨版本。用戶說「打包原始碼給客戶」「交付原始碼」「原始碼交付包」，或想拿掉專案裡的 git、CI/CD、Docker 相關檔案再交出去時使用。
---

# 客戶交付包

目標是做出一份**乾淨交付包**：客戶拿到後，照著依賴清單安裝、填好 `.env` 就能跑；裡面沒有版本控制紀錄、CI/CD 與部署設定，也沒有內部資訊。

**原始專案保持唯讀**：所有排除動作都在 scratchpad 的副本上做，不刪除、不修改原始專案裡的任何檔案。

## 步驟

### 1. 盤點

列出專案根目錄，再深入每個子目錄，把每個檔案歸到下面的類別。盤點範圍要包含隱藏檔、子目錄裡的 `.gitignore`/`.gitkeep`，還有 README 與 docs 的內容（部署教學、內部網址常寫在這些地方）。

| 類別 | 常見項目 | 預設 |
|---|---|---|
| 版本控制 | `.git/`、`.gitignore`、`.gitattributes`、`.gitmodules`、`.gitkeep`（所有層級） | 排除 |
| CI/CD | `.gitlab-ci.yml`、`.github/`、`Jenkinsfile`、`bitbucket-pipelines.yml`、`.circleci/`、`azure-pipelines.yml` | 排除 |
| 部署 / 容器 | `Dockerfile*`、`.dockerignore`、`docker/`、`docker-compose*`、`k8s/`、`helm/`、`deploy/`、`terraform/`、`Procfile`、`vercel.json`、`fly.toml` | 排除 |
| 程式碼裡的部署功能 | 產生 K8s / CI 設定的指令（例如 artisan command、npm script、Makefile target）。用 grep 搜 `kubernetes\|k8s\|argocd\|helm\|deploy` 找出來 | 需判斷：排除前先確認沒有被其他程式碼引用 |
| 內部開發工具 | `CLAUDE.md`、`AGENTS.md`、`.claude/`、`.cursor/`、`.idea/`、`.vscode/`、`.DS_Store`、內部開發規範文件 | 建議排除，需確認 |
| 機密 / 本機產物 | `.env`（`.env.example` 除外）、`*.pem`、`*.key`、log、`vendor/`、`node_modules/`、build 產物 | 排除 |
| 需判斷 | README（常混有內部 repo、部署教學）、測試、DB 文件、程式碼排版工具設定 | 問用戶 |
| 執行必需 | 原始碼、依賴清單與 lockfile、`.env.example`、執行框架需要的空目錄 | 保留 |

**機密掃描**：用 grep 搜尋寫死的 token、密碼、私鑰、內部網域、公司帳號 email。要掃全部檔案，**保留區也要掃**。找到的每一筆都標出檔案與行號。
- 機密在排除區：一樣要告訴用戶，並建議撤銷該憑證，因為它還留在內部 repo 的歷史裡。
- 機密在保留區（例如程式碼註解裡有內部網域）：列為需判斷項。要清除就得修改檔案，修改只做在副本上。

**完成條件**：專案裡每個檔案或目錄都落在某個類別裡，每一筆機密掃描結果都有對應的處理方式。

### 2. 確認

把盤點結果整理成表格給用戶，分成「排除 / 需判斷 / 保留」三區，機密發現放在最上面。**等用戶回覆，確認後才打包。** 用戶的決定就是排除清單。

### 3. 打包

把排除清單寫成 rsync exclude 格式的檔案（一行一個 pattern；以 `/` 開頭表示專案根目錄），放在 scratchpad，然後執行：

```bash
bash <skill 目錄>/scripts/package.sh <專案路徑> <exclude 檔> <輸出目錄>
```

腳本會做這幾件事：
- 把專案複製到 `<輸出目錄>/<專案名>/`，套用排除清單；`.git` 不論清單有沒有寫都會排除。
- 保留目錄結構：佔位檔被排除後留下的空目錄仍然存在。
- 掃描副本裡的機密。
- 壓成 `<輸出目錄>/<專案名>.zip`。

用戶同意的檔案修改（例如清掉註解裡的內部網域、改寫 README），直接改 `<輸出目錄>/<專案名>/` 裡的副本，改完再執行一次腳本，帶 `--zip-only` 參數重新壓縮。

### 4. 驗證「可執行」

在副本上檢查：
- 腳本最後的機密掃描沒有結果，或每筆結果都經用戶確認可以保留。
- 依賴清單和 lockfile 都在（例如 `composer.json`/`.lock`、`package.json`/lock、`requirements.txt`、`go.sum`）。
- `.env.example` 或同等的設定範本都在。
- 框架需要的可寫目錄都在（例如 Laravel 的 `storage/*`、`bootstrap/cache`）。
- 用 grep 找保留下來的檔案裡，有沒有引用已排除的路徑（例如 `package.json` 的 scripts 呼叫 `docker/run.sh`、README 指向 `Dockerfile`）。找到就列給用戶。

**完成條件**：上面每一項都檢查過，並寫明結果。

### 5. 回報

給用戶這些資訊：
- zip 的完整絕對路徑。
- 排除了哪些項目。
- 驗證結果。
- 需要用戶後續處理的事（例如撤銷外洩的憑證）。

最後提醒用戶：交付前再確認一次，交付包裡沒有其他客戶的名稱、資料或內部資訊。
