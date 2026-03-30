# ATDD: SPEC-002 自動更新

> [Derived] 從 SPEC-002-auto-update.md 推導
> 追溯: 每個測試案例對應一個 Scenario / AC

---

## 1. 版本檢查

### T-002-01: 有新版本 [Source: SPEC-002 Scenario: 有新版本]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 降版 Claude Code: `npm install -g @anthropic-ai/claude-code@<old>` | 安裝舊版 | — |
| 2 | 確認本機版本 | `claude --version` 顯示舊版 | — |
| 3 | 手動執行 `scripts/update-claude.sh` | exit 0 | AC-2 |
| 4 | 確認版本已更新 | `claude --version` 顯示新版 | AC-2 |
| 5 | 檢查 log | 包含 `Updated: <old> → <new>` | AC-2 |

### T-002-02: 已是最新 [Source: SPEC-002 Scenario: 已是最新]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認已是最新版 | `npm view` 與 `claude --version` 相同 | — |
| 2 | 手動執行 `scripts/update-claude.sh` | exit 0 | AC-3 |
| 3 | 檢查 log | 包含 `No update needed` | AC-3 |
| 4 | 確認服務未重啟 | PID 不變 | AC-3 |

### T-002-03: npm 網路錯誤 [Source: SPEC-002 Scenario: npm 網路錯誤]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 暫時修改 npm registry 到無效 URL | `npm config set registry http://invalid.local` | — |
| 2 | 手動執行 `scripts/update-claude.sh` | exit ≠ 0 | AC-7 |
| 3 | 檢查 log | 包含錯誤訊息，且有「retry」字樣（表示重試過 1 次） | AC-7 |
| 4 | 還原 npm registry | `npm config delete registry` | — |

### T-002-04: claude 不在 PATH [Source: SPEC-002 Scenario: claude 指令不在 PATH]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認 `claude-path` 檔案存在（setup 時生成） | 包含 claude 完整路徑 | — |
| 2 | 暫時修改 PATH 排除 claude | `export PATH=/usr/bin:/bin` | — |
| 3 | 執行 `scripts/update-claude.sh` | 使用 claude-path fallback 正常執行 | AC-9 |
| 4 | 還原 PATH | — | — |

### T-002-05: claude-path 也不存在 [Derived: T-002-04 邊界案例]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 修改 PATH 排除 claude | — | — |
| 2 | 刪除 `claude-path` 檔案 | — | — |
| 3 | 執行 `scripts/update-claude.sh` | exit ≠ 0 | AC-9 |
| 4 | 檢查 log | 包含 `claude not found` | AC-9 |

---

## 2. 版本解析

### T-002-06: 版本號提取 [Source: SPEC-002 Scenario: 標準輸出格式]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 執行 `claude --version` | 有輸出 | — |
| 2 | 用 `grep -oE '[0-9]+\.[0-9]+\.[0-9]+'` 解析 | 提取出純數字版本號如 `1.0.21` | — |

---

## 3. 版本比對

### T-002-07: 版本比較正確性 [Source: SPEC-002 Scenario: 版本比較]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | `version_gt "1.10.0" "1.9.5"` | return 0 (true) | — |
| 2 | `version_gt "2.0.0" "1.99.99"` | return 0 (true) | — |
| 3 | `version_gt "1.0.0" "1.0.0"` | return 1 (false, equal) | — |
| 4 | `version_gt "1.0.0" "1.0.1"` | return 1 (false) | — |
| 5 | `version_gt "1.0.10" "1.0.9"` | return 0 (true) | — |

> **[TODO]** 可將此表轉為自動化 shell test：`source update-claude.sh` 後直接呼叫 `version_gt`

---

## 4. 版本鎖定

### T-002-08: PIN_VERSION 需安裝 [Source: SPEC-002 Scenario: 鎖定版本且需安裝]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 設定 `PIN_VERSION="<target>"` (已知存在的舊版) | — | — |
| 2 | 安裝一個更舊的版本 | 本機版本 < target | — |
| 3 | 執行 `scripts/update-claude.sh` | 安裝 target 版本 | AC-4 |
| 4 | `claude --version` | 顯示 target 版本，非最新版 | AC-4 |

### T-002-09: PIN_VERSION 已匹配 [Source: SPEC-002 Scenario: 鎖定版本且已匹配]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 設定 `PIN_VERSION` 等於當前版本 | — | — |
| 2 | 執行 `scripts/update-claude.sh` | exit 0 | AC-4 |
| 3 | 檢查 log | 包含「No update needed」或「already at pinned version」 | AC-4 |
| 4 | 確認無 npm install 執行 | 版本未變 | AC-4 |

### T-002-10: PIN_VERSION 不存在 [Source: SPEC-002 Scenario: 鎖定版本不存在]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 設定 `PIN_VERSION="99.99.99"` | — | — |
| 2 | 記錄當前版本 | — | — |
| 3 | 執行 `scripts/update-claude.sh` | exit ≠ 0 或 exit 0 with error log | AC-10 |
| 4 | 檢查 log | 包含「版本 99.99.99 不存在」 | AC-10 |
| 5 | `claude --version` | 仍為原版本（未變更） | AC-10 |

---

## 5. 版本上限

### T-002-11: MAX_VERSION 未超過 [Source: SPEC-002 Scenario: 最新版未超過上限]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 設定 `MAX_VERSION="999.0.0"`（極高上限） | — | — |
| 2 | 降版 Claude Code | — | — |
| 3 | 執行 `scripts/update-claude.sh` | 正常更新 | AC-5 |

### T-002-12: MAX_VERSION 超過 [Source: SPEC-002 Scenario: 最新版超過上限]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 設定 `MAX_VERSION="0.0.1"`（極低上限） | — | — |
| 2 | 執行 `scripts/update-claude.sh` | 跳過更新 | AC-5 |
| 3 | 檢查 log | 包含「超過上限」字樣 | AC-5 |

### T-002-13: PIN 與 MAX 同時設定 [Source: SPEC-002 Scenario: PIN 與 MAX 同時設定]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 設定 `PIN_VERSION` 和 `MAX_VERSION` | — | — |
| 2 | 執行 `scripts/update-claude.sh` | 行為遵循 PIN_VERSION | AC-4 |
| 3 | 確認 MAX_VERSION 被忽略 | log 不含 MAX_VERSION 相關訊息 | AC-4 |

---

## 6. Dry-Run 模式

### T-002-14: Dry-run 有新版 [Source: SPEC-002 Scenario: Dry-run 有新版]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 降版 Claude Code | — | — |
| 2 | 記錄當前版本和 log 檔案大小 | — | — |
| 3 | 執行 `scripts/update-claude.sh --dry-run` | exit 0 | AC-6 |
| 4 | 檢查 stdout | 包含「新版本 X.Y.Z 可用」 | AC-6 |
| 5 | `claude --version` | 仍為舊版（未安裝） | AC-6 |
| 6 | 檢查 log 檔案大小 | 未增長（未寫 log） | AC-6 |
| 7 | 檢查服務 PID | 未變化（未重啟） | AC-6 |

### T-002-15: Dry-run 已最新 [Source: SPEC-002 Scenario: Dry-run 已最新]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認已是最新版 | — | — |
| 2 | 執行 `scripts/update-claude.sh --dry-run` | exit 0 | AC-6 |
| 3 | 檢查 stdout | 包含「已是最新版本」 | AC-6 |

---

## 7. 更新後重啟

### T-002-16: Linux 重啟 [Source: SPEC-002 Scenario: Linux 重啟]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 降版 Claude Code | — | — |
| 2 | 記錄服務 PID | PID_BEFORE | — |
| 3 | 執行 `scripts/update-claude.sh` | exit 0 | AC-2 |
| 4 | 檢查服務 PID | PID_AFTER ≠ PID_BEFORE | AC-2 |
| 5 | `systemctl --user is-active $SERVICE_NAME` | `active` | AC-2 |

### T-002-17: macOS 重啟 [Source: SPEC-002 Scenario: macOS 重啟]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 降版 Claude Code | — | — |
| 2 | 記錄 PID（從 `launchctl list`） | PID_BEFORE | — |
| 3 | 執行 `scripts/update-claude.sh` | exit 0 | AC-2 |
| 4 | 檢查 PID | PID_AFTER ≠ PID_BEFORE | AC-2 |

---

## 8. Log 記錄與輪替

### T-002-18: 更新成功 log 格式 [Source: SPEC-002 Scenario: 更新成功 log]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 觸發一次成功更新 | — | — |
| 2 | 讀取 updater.log 最後一行 | 匹配 `\[\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\] Updated:.*→` | AC-2 |

### T-002-19: Log 輪替 [Source: SPEC-002 Scenario: Log 輪替]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 設定 `LOG_RETENTION_DAYS=0` | — | — |
| 2 | 在 log 目錄建立假的舊 log 檔案 | `touch -t 202501010000 old.log` | — |
| 3 | 執行 `scripts/update-claude.sh` | — | AC-8 |
| 4 | 檢查舊 log 檔案 | 已刪除 | AC-8 |
| 5 | 檢查當次 log | 仍存在（不刪除自己） | AC-8 |

---

## 9. 定時排程

### T-002-20: Linux 排程已註冊 [Source: SPEC-002 Scenario: Linux 排程]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 執行 `linux/setup.sh` | exit 0 | AC-1 |
| 2 | `systemctl --user list-timers` | 顯示 `$SERVICE_NAME-updater.timer`，含下次觸發時間 | AC-1 |
| 3 | 檢查 OnCalendar | 匹配 `*-*-* UPDATE_HOUR:00:00` | AC-1 |

### T-002-21: Linux 錯過排程補執行 [Source: SPEC-002 Scenario: 錯過排程時間]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 檢查 timer unit 設定 | 包含 `Persistent=true` | AC-1 |

---

## 追溯矩陣

| AC | 測試案例 | 覆蓋 |
|----|----------|:---:|
| AC-1 | T-002-20, T-002-21 | ✅ |
| AC-2 | T-002-01, T-002-16, T-002-17, T-002-18 | ✅ |
| AC-3 | T-002-02 | ✅ |
| AC-4 | T-002-08, T-002-09, T-002-13 | ✅ |
| AC-5 | T-002-11, T-002-12 | ✅ |
| AC-6 | T-002-14, T-002-15 | ✅ |
| AC-7 | T-002-03 | ✅ |
| AC-8 | T-002-19 | ✅ |
| AC-9 | T-002-04, T-002-05 | ✅ |
| AC-10 | T-002-10 | ✅ |
