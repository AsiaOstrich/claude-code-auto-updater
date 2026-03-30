# ATDD: SPEC-003 狀態面板 CLI

> [Derived] 從 SPEC-003-status-cli.md 推導
> 追溯: 每個測試案例對應一個 Scenario / AC

---

## 1. 服務狀態查詢

### T-003-01: 服務運行中 [Source: SPEC-003 Scenario: 服務運行中]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認服務已安裝並運行 | — | — |
| 2 | 執行 `scripts/status.sh` | exit 0 | AC-1 |
| 3 | 檢查輸出 | 包含 `Running` | AC-1 |
| 4 | 檢查輸出 | 包含 `PID:` 後接數字 | AC-1 |
| 5 | 檢查輸出 | 包含 `Uptime:` | AC-1 |

### T-003-02: 服務已停止 [Source: SPEC-003 Scenario: 服務已停止]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 手動停止服務 | — | — |
| 2 | 執行 `scripts/status.sh` | exit 0 | AC-2 |
| 3 | 檢查輸出 | 包含 `Stopped` | AC-2 |
| 4 | 檢查輸出 | 不包含 `PID:` 後接數字 | AC-2 |

### T-003-03: 服務未安裝 [Source: SPEC-003 Scenario: 服務未安裝]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認服務未安裝（或已 uninstall） | — | — |
| 2 | 執行 `scripts/status.sh` | exit 0 | — |
| 3 | 檢查輸出 | 包含 `Not installed` | — |
| 4 | 檢查輸出 | 包含 setup 指令提示 | — |

---

## 2. 版本與設定顯示

### T-003-04: 正常顯示 [Source: SPEC-003 Scenario: 正常顯示]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認服務已安裝 | — | — |
| 2 | 執行 `scripts/status.sh` | exit 0 | AC-4 |
| 3 | 檢查輸出 | 包含 `Version:` 後接版本號（x.y.z 格式） | AC-4 |
| 4 | 檢查輸出 | 包含 `Platform:` 後接 `Linux` 或 `macOS` 或 `Windows` | AC-3 |
| 5 | 檢查輸出 | 包含 `Command:` 後接 CLAUDE_COMMAND 片段 | AC-4 |
| 6 | 檢查輸出 | 包含 `WorkDir:` 後接路徑 | AC-4 |
| 7 | 檢查輸出 | 包含 `Schedule:` 後接 UPDATE_HOUR | AC-4 |

---

## 3. 更新歷史

### T-003-05: 預設顯示 [Source: SPEC-003 Scenario: 預設顯示]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認 updater.log 至少有 3 筆記錄 | — | — |
| 2 | 執行 `scripts/status.sh` | exit 0 | AC-5 |
| 3 | 檢查 Last Update Check 區塊 | 顯示 1 筆記錄（最近的） | AC-5 |
| 4 | 檢查記錄內容 | 包含時間戳和結果 | AC-5 |

### T-003-06: 指定筆數 [Source: SPEC-003 Scenario: 指定筆數]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認 updater.log 至少有 10 筆記錄 | — | — |
| 2 | 執行 `scripts/status.sh --log 10` | exit 0 | AC-6 |
| 3 | 計算更新記錄行數 | 顯示 10 筆 | AC-6 |

### T-003-07: 指定筆數超過實際記錄 [Derived: T-003-06 邊界案例]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認 updater.log 有 3 筆記錄 | — | — |
| 2 | 執行 `scripts/status.sh --log 100` | exit 0 | AC-6 |
| 3 | 計算更新記錄行數 | 顯示 3 筆（全部，不報錯） | AC-6 |

### T-003-08: 無更新記錄 [Source: SPEC-003 Scenario: 無更新記錄]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 刪除或確認 updater.log 不存在 | — | — |
| 2 | 執行 `scripts/status.sh` | exit 0 | AC-5 |
| 3 | 檢查輸出 | 包含 `No update history` | AC-5 |

---

## 4. 平台自動偵測

### T-003-09: Linux 偵測 [Source: SPEC-003 Scenario: Linux]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 在 Linux 上執行 `scripts/status.sh` | exit 0 | AC-3 |
| 2 | 檢查 Platform 欄位 | 包含 `Linux (systemd)` | AC-3 |
| 3 | 確認使用 systemctl 查詢 | 服務狀態正確反映 systemctl 結果 | AC-3 |

### T-003-10: macOS 偵測 [Source: SPEC-003 Scenario: macOS]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 在 macOS 上執行 `scripts/status.sh` | exit 0 | AC-3 |
| 2 | 檢查 Platform 欄位 | 包含 `macOS (launchd)` | AC-3 |
| 3 | 確認使用 launchctl 查詢 | 服務狀態正確反映 launchctl 結果 | AC-3 |

### T-003-11: Windows 偵測 [Source: SPEC-003 Scenario: Windows]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 在 Windows 上執行 `scripts/status.ps1` | 無錯誤 | AC-7 |
| 2 | 檢查 Platform 欄位 | 包含 `Windows (Task Scheduler)` | AC-7 |
| 3 | 確認使用 Get-ScheduledTask 查詢 | 任務狀態正確 | AC-7 |

---

## 追溯矩陣

| AC | 測試案例 | 覆蓋 |
|----|----------|:---:|
| AC-1 | T-003-01 | ✅ |
| AC-2 | T-003-02 | ✅ |
| AC-3 | T-003-04, T-003-09, T-003-10 | ✅ |
| AC-4 | T-003-04 | ✅ |
| AC-5 | T-003-05, T-003-08 | ✅ |
| AC-6 | T-003-06, T-003-07 | ✅ |
| AC-7 | T-003-11 | ✅ |
