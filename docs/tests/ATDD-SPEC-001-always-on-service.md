# ATDD: SPEC-001 持續在線服務

> [Derived] 從 SPEC-001-always-on-service.md 推導
> 追溯: 每個測試案例對應一個 Scenario / AC

---

## 1. 設定檔

### T-001-01: 設定檔載入 [Source: SPEC-001 Scenario: 設定檔載入]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 建立 `config.env`，填入有效設定 | 檔案存在 | — |
| 2 | 執行 `setup.sh` | 腳本正常結束 (exit 0) | AC-6 |
| 3 | 確認服務設定檔已生成 | Linux: `~/.config/systemd/user/$SERVICE_NAME.service` 存在<br>macOS: `~/Library/LaunchAgents/com.$SERVICE_NAME.plist` 存在 | AC-3 |
| 4 | 確認服務已啟動 | Linux: `systemctl --user is-active` = active<br>macOS: `launchctl list` 顯示 PID | AC-3 |

### T-001-02: 設定檔不存在 [Source: SPEC-001 Scenario: 設定檔不存在]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確保 `config.env` 不存在 | 檔案不存在 | — |
| 2 | 執行 `setup.sh` | exit code ≠ 0 | — |
| 3 | 檢查 stderr 輸出 | 包含 `config.env` 和 `config.env.example` 字樣 | — |

---

## 2. Linux 保活

### T-001-03: Linux 正常啟動 [Source: SPEC-001 Scenario: 正常啟動 (Linux)]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 執行 `linux/setup.sh` | exit 0 | AC-3 |
| 2 | `systemctl --user is-active $SERVICE_NAME` | `active` | AC-3 |
| 3 | `systemctl --user show $SERVICE_NAME --property=MainPID` | PID > 0 | AC-3 |
| 4 | 確認 process 的 CWD | `ls -l /proc/<PID>/cwd` 指向 `CLAUDE_WORKING_DIR` | AC-7 |

### T-001-04: Linux 異常退出重啟 [Source: SPEC-001 Scenario: 異常退出重啟 (Linux)]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 記錄當前 PID | `PID_BEFORE=$( systemctl --user show ... --property=MainPID )` | — |
| 2 | `kill -9 $PID_BEFORE` | process 終止 | — |
| 3 | 等待 6 秒 | — | — |
| 4 | `systemctl --user is-active $SERVICE_NAME` | `active` | AC-1 |
| 5 | 記錄新 PID | `PID_AFTER` ≠ `PID_BEFORE` 且 > 0 | AC-1 |

### T-001-05: Linux 手動停止 [Source: SPEC-001 Scenario: 使用者手動停止]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | `systemctl --user stop $SERVICE_NAME` | exit 0 | — |
| 2 | 等待 2 秒 | — | — |
| 3 | `systemctl --user is-active $SERVICE_NAME` | `inactive` | — |
| 4 | 等待 10 秒 | — | — |
| 5 | `systemctl --user is-active $SERVICE_NAME` | 仍然 `inactive`（不自動重啟） | — |

### T-001-06: Linux Linger 啟用 [Source: SPEC-001 Scenario: Linger 啟用]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 執行 `linux/setup.sh` | exit 0 | — |
| 2 | `loginctl show-user $USER --property=Linger` | `Linger=yes` | AC-2 |

---

## 3. macOS 保活

### T-001-07: macOS 正常啟動 [Source: SPEC-001 Scenario: 正常啟動 (macOS)]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 執行 `macos/setup.sh` | exit 0 | AC-3 |
| 2 | `launchctl list com.$SERVICE_NAME` | 輸出第一欄為數字 PID（非 `-`） | AC-3 |
| 3 | 檢查 plist 中 WorkingDirectory | 等於 `CLAUDE_WORKING_DIR` 展開值 | AC-7 |
| 4 | 檢查 plist 中路徑 | 不包含 `~/`，使用完整路徑 | — |

### T-001-08: macOS 異常退出重啟 [Source: SPEC-001 Scenario: 異常退出重啟 (macOS)]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 從 `launchctl list` 取得 PID | PID_BEFORE > 0 | — |
| 2 | `kill $PID_BEFORE` | process 終止 | — |
| 3 | 等待 12 秒（ThrottleInterval + buffer） | — | — |
| 4 | `launchctl list com.$SERVICE_NAME` | 新 PID ≠ PID_BEFORE 且 > 0 | AC-1 |

### T-001-09: macOS ThrottleInterval [Source: SPEC-001 Scenario: 快速失敗 throttle]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 檢查生成的 plist | 包含 `<key>ThrottleInterval</key><integer>5</integer>` | — |

---

## 4. Windows 保活

### T-001-10: Windows 正常啟動 [Source: SPEC-001 Scenario: 正常啟動 (Windows)]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 以管理員執行 `setup.ps1` | 無錯誤 | AC-3 |
| 2 | `Get-ScheduledTask -TaskName "$SERVICE_NAME-watchdog"` | State = `Running` | AC-3 |
| 3 | 檢查 claude process 是否存在 | `Get-Process` 找到 claude | AC-3 |

### T-001-11: Windows 異常退出重啟 [Source: SPEC-001 Scenario: 異常退出重啟 (Windows)]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 取得 claude process PID | PID_BEFORE | — |
| 2 | `Stop-Process -Id $PID_BEFORE -Force` | process 終止 | — |
| 3 | 等待 8 秒 | — | — |
| 4 | 檢查 claude process | 新 PID 存在且 ≠ PID_BEFORE | AC-1 |

### T-001-12: Windows Watchdog 正常停止 [Source: SPEC-001 Scenario: Watchdog 正常停止]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認 watchdog 正在運行 | Scheduled Task state = Running | — |
| 2 | 建立 sentinel 檔案 `$LOG_DIR\.stop-watchdog` | 檔案存在 | — |
| 3 | 等待 10 秒 | — | — |
| 4 | 檢查 watchdog process | 已停止 | AC-7 |
| 5 | 檢查 sentinel 檔案 | 已被 watchdog 刪除 | AC-7 |

---

## 5. 解除安裝

### T-001-13: 乾淨移除 [Source: SPEC-001 Scenario: 乾淨移除]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認服務已安裝並運行 | — | — |
| 2 | 執行 uninstall 腳本 | exit 0 | AC-5 |
| 3 | 檢查服務狀態 | 不存在 / inactive | AC-5 |
| 4 | 檢查服務設定檔 | 已刪除 | AC-5 |

### T-001-14: 解除安裝保留 Log [Source: SPEC-001 Scenario: 保留 Log]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認 log 目錄有檔案 | — | — |
| 2 | 執行 uninstall 腳本 | exit 0 | — |
| 3 | 檢查 log 目錄 | 仍存在，檔案保留 | — |
| 4 | 檢查 stdout 輸出 | 包含 log 目錄位置提示 | — |

### T-001-15: Windows 安全停止 [Source: SPEC-001 Scenario: Windows 安全停止]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 確認 watchdog 正在運行 | — | — |
| 2 | 執行 `uninstall.ps1` | — | — |
| 3 | 檢查 sentinel 檔案建立 | 暫時存在 | — |
| 4 | 等待最多 30 秒 | watchdog 退出 | AC-7 |
| 5 | 檢查 Scheduled Task | 已移除 | AC-5 |
| 6 | 檢查 sentinel 檔案 | 已清理 | — |

---

## 6. 冪等安裝

### T-001-16: 重複安裝 [Source: SPEC-001 Scenario: 重複安裝]

| Step | Action | Expected | AC |
|------|--------|----------|-----|
| 1 | 執行 setup 腳本（首次） | exit 0，服務啟動 | AC-6 |
| 2 | 修改 `config.env` 的 `CLAUDE_COMMAND` | — | — |
| 3 | 再次執行 setup 腳本 | exit 0，無錯誤 | AC-6 |
| 4 | 確認服務使用新設定運行 | 服務設定檔包含新 CLAUDE_COMMAND | AC-6 |

---

## 追溯矩陣

| AC | 測試案例 | 覆蓋 |
|----|----------|:---:|
| AC-1 | T-001-04, T-001-08, T-001-11 | ✅ |
| AC-2 | T-001-06 | ✅ |
| AC-3 | T-001-01, T-001-03, T-001-07, T-001-10 | ✅ |
| AC-4 | [Implicit: 所有 setup 腳本不使用 sudo] | ✅ |
| AC-5 | T-001-13, T-001-15 | ✅ |
| AC-6 | T-001-01, T-001-16 | ✅ |
| AC-7 | T-001-12, T-001-15 | ✅ |
