# [SPEC-003] Feature: Status CLI (狀態面板)

> Status: **Approved** | Priority: P1 | Refs: REQ-004 | Created: 2026-03-30 | Approved: 2026-03-30

## Overview

提供 `scripts/status.sh`（macOS/Linux）和 `scripts/status.ps1`（Windows）指令，
一鍵查看 Claude Code 服務狀態、版本、更新歷史，自動偵測平台並使用對應查詢方式。

## Motivation

不同平台查看服務狀態的方式各異（systemctl / launchctl / schtasks），
使用者不需記住平台特定指令，統一的 status 腳本降低認知負擔。

## Terminology

沿用 SPEC-001 定義：`SERVICE_NAME`、`SERVICE_LABEL`。

---

## Requirements

### Requirement: 服務狀態查詢

系統 SHALL 顯示 Claude Code 服務的運行狀態。

#### Scenario: 服務運行中
- **GIVEN** Claude Code 服務正在運行
- **WHEN** 執行 `status.sh`
- **THEN** 顯示「Running」、PID、uptime

#### Scenario: 服務已停止
- **GIVEN** Claude Code 服務未運行
- **WHEN** 執行 `status.sh`
- **THEN** 顯示「Stopped」

#### Scenario: 服務未安裝
- **GIVEN** 尚未執行 setup 腳本
- **WHEN** 執行 `status.sh`
- **THEN** 顯示「Not installed」並提示執行 setup

### Requirement: 版本與設定顯示

系統 SHALL 顯示目前版本和關鍵設定。

#### Scenario: 正常顯示
- **GIVEN** Claude Code 已安裝
- **WHEN** 執行 `status.sh`
- **THEN** 顯示：版本號、平台名稱、CLAUDE_COMMAND、CLAUDE_WORKING_DIR、UPDATE_HOUR

### Requirement: 更新歷史

系統 SHALL 顯示最近的更新檢查記錄。

#### Scenario: 預設顯示
- **GIVEN** updater.log 存在
- **WHEN** 執行 `status.sh`
- **THEN** 顯示最近 1 筆更新記錄（時間 + 結果）

#### Scenario: 指定筆數
- **GIVEN** updater.log 存在且有多筆記錄
- **WHEN** 執行 `status.sh --log 10`
- **THEN** 顯示最近 10 筆更新記錄

#### Scenario: 無更新記錄
- **GIVEN** updater.log 不存在或為空
- **WHEN** 執行 `status.sh`
- **THEN** 顯示「No update history」

### Requirement: 平台自動偵測

系統 SHALL 自動偵測當前平台並使用對應指令。

#### Scenario: Linux
- **GIVEN** `uname -s` 回傳 "Linux"
- **WHEN** 查詢服務狀態
- **THEN** 使用 `systemctl --user is-active $SERVICE_NAME` 和相關 `show` 指令

#### Scenario: macOS
- **GIVEN** `uname -s` 回傳 "Darwin"
- **WHEN** 查詢服務狀態
- **THEN** 使用 `launchctl list com.${SERVICE_NAME}` 並解析 PID

#### Scenario: Windows
- **GIVEN** 平台為 Windows
- **WHEN** 執行 `status.ps1`
- **THEN** 使用 `Get-ScheduledTask` 查詢 watchdog 任務狀態，並檢查 watchdog process 是否運行

---

## Technical Design

### 輸出格式

```
╔══════════════════════════════════════╗
║   Claude Code Auto-Updater Status   ║
╠══════════════════════════════════════╣
║  Service:  Running (PID: 12345)     ║
║  Version:  1.0.23                   ║
║  Uptime:   3d 14h 22m              ║
║  Platform: Linux (systemd)          ║
╠══════════════════════════════════════╣
║  Last Update Check                  ║
║  Time:     2026-03-30 04:00:01      ║
║  Result:   No update available      ║
╠══════════════════════════════════════╣
║  Config                             ║
║  Command:  claude --channels ...    ║
║  WorkDir:  /home/user/workspace     ║
║  Schedule: Daily at 04:00           ║
╚══════════════════════════════════════╝
```

### 平台偵測邏輯

```bash
detect_platform() {
    case "$(uname -s)" in
        Linux*)  echo "linux" ;;
        Darwin*) echo "macos" ;;
        *)       echo "unsupported" ;;
    esac
}
```

### 狀態查詢（各平台）

**Linux:**
```bash
systemctl --user is-active "$SERVICE_NAME"    # active / inactive / unknown
systemctl --user show "$SERVICE_NAME" --property=MainPID
systemctl --user show "$SERVICE_NAME" --property=ActiveEnterTimestamp
```

**macOS:**
```bash
launchctl list "com.${SERVICE_NAME}" 2>/dev/null
# 輸出格式: PID\tStatus\tLabel
# PID = "-" 表示未運行
```

**Windows (status.ps1):**
```powershell
$task = Get-ScheduledTask -TaskName "$SERVICE_NAME-watchdog" -ErrorAction SilentlyContinue
$task.State  # Running / Ready / Disabled
# 檢查 watchdog process
Get-Process -Name "powershell" | Where-Object { $_.CommandLine -like "*watchdog*" }
```

### 更新歷史讀取

```bash
tail -n "$LOG_LINES" "$LOG_DIR/updater.log"
```

---

## Acceptance Criteria

- AC-1: 服務運行中時顯示 Running + PID
- AC-2: 服務停止時顯示 Stopped
- AC-3: 自動偵測 Linux / macOS 並使用對應查詢
- AC-4: 顯示 Claude Code 版本號
- AC-5: 顯示最近更新記錄
- AC-6: `--log N` 控制顯示筆數
- AC-7: Windows 有對應的 `status.ps1` 可查詢狀態

---

## Test Plan

- [ ] Linux: 服務運行中執行 status.sh → 顯示 Running + PID
- [ ] Linux: 停止服務後執行 → 顯示 Stopped
- [ ] macOS: 服務運行中執行 status.sh → 顯示 Running + PID
- [ ] macOS: 停止服務後執行 → 顯示 Stopped
- [ ] Windows: 執行 status.ps1 → 顯示 watchdog 任務狀態
- [ ] 未安裝時執行 → 顯示 Not installed
- [ ] `--log 10` → 顯示 10 筆記錄
- [ ] 無 log 時顯示 No update history

---

## Files Affected

| 檔案 | 動作 | 說明 |
|------|------|------|
| `scripts/status.sh` | 新增 | macOS + Linux 狀態面板 CLI |
| `scripts/status.ps1` | 新增 | Windows 狀態面板 CLI |
