# [SPEC-001] Feature: Always-On Service (持續在線服務)

> Status: **Approved** | Priority: P0 | Refs: REQ-001 | Created: 2026-03-30 | Approved: 2026-03-30

## Overview

提供跨平台的 Claude Code 常駐服務機制，process 異常退出後自動重啟，
系統重開機後自動啟動，使用各 OS 原生服務管理工具。

## Motivation

使用者目前用 tmux 手動管理 Claude Code，存在以下問題：
- Process crash 後無人發現，服務中斷
- 系統重開機後需手動重啟
- 不同平台操作方式不一致

本規格統一三平台的保活機制，讓使用者只需執行一個 setup 腳本即可完成配置。

## Terminology

| 術語 | 定義 |
|------|------|
| `SERVICE_NAME` | `config.env` 中設定的服務名稱，如 `claude-code-always-on` |
| `SERVICE_LABEL` | macOS launchd 專用識別，衍生自 `com.${SERVICE_NAME}` |
| `UPDATER_LABEL` | macOS launchd 更新排程識別，衍生自 `com.${SERVICE_NAME}-updater` |

---

## Requirements

### Requirement: 設定檔

系統 SHALL 使用 `config.env` 作為唯一設定來源。

#### Scenario: 設定檔載入
- **GIVEN** `config.env` 存在於專案根目錄
- **WHEN** setup 腳本執行
- **THEN** 讀取所有設定值並生成對應的平台服務設定

#### Scenario: 設定檔不存在
- **GIVEN** `config.env` 不存在
- **WHEN** setup 腳本執行
- **THEN** 顯示錯誤訊息並提示使用者從 `config.env.example` 複製

### Requirement: Linux 保活 (systemd)

系統 SHALL 使用 systemd user service 管理 Claude Code process。

#### Scenario: 正常啟動
- **GIVEN** `linux/setup.sh` 已執行成功
- **WHEN** 系統開機或使用者登入
- **THEN** Claude Code 使用 `CLAUDE_COMMAND` 在 `CLAUDE_WORKING_DIR` 下啟動

#### Scenario: 異常退出重啟
- **GIVEN** Claude Code 服務正在運行
- **WHEN** process 異常退出 (exit code ≠ 0)
- **THEN** systemd 在 5 秒後自動重啟 process

#### Scenario: 使用者手動停止
- **GIVEN** Claude Code 服務正在運行
- **WHEN** 使用者執行 `systemctl --user stop $SERVICE_NAME`
- **THEN** 服務停止且不自動重啟（直到 `start` 或重開機）

#### Scenario: Linger 啟用
- **GIVEN** setup 腳本執行
- **WHEN** 安裝完成
- **THEN** 自動執行 `loginctl enable-linger $USER`，確保服務在使用者未登入時也能運行

### Requirement: macOS 保活 (launchd)

系統 SHALL 使用 launchd user agent 管理 Claude Code process。

#### Scenario: 正常啟動
- **GIVEN** `macos/setup.sh` 已執行成功
- **WHEN** 使用者登入
- **THEN** Claude Code 使用設定的指令啟動

#### Scenario: 異常退出重啟
- **GIVEN** Claude Code 服務正在運行
- **WHEN** process 異常退出
- **THEN** launchd 自動重啟 process（KeepAlive=true）

#### Scenario: 快速失敗 throttle（平台差異）
- **GIVEN** Claude Code 服務正在運行
- **WHEN** process 在 10 秒內連續退出
- **THEN** launchd 預設 throttle 延遲重啟（ThrottleInterval=10）
- **NOTE** 此行為與 Linux systemd `RestartSec=5` 不同，屬平台固有限制。plist 中設定 `ThrottleInterval=5` 以盡量對齊 Linux 行為。

### Requirement: Windows 保活 (Task Scheduler + Watchdog)

系統 SHALL 使用 Task Scheduler 搭配 watchdog 腳本管理 Claude Code process。

#### Scenario: 正常啟動
- **GIVEN** `windows/setup.ps1` 已執行成功
- **WHEN** 使用者登入
- **THEN** watchdog.ps1 啟動並執行 Claude Code

#### Scenario: 異常退出重啟
- **GIVEN** Claude Code 在 watchdog 迴圈中運行
- **WHEN** process 退出
- **THEN** watchdog 等待 5 秒後重啟 process

#### Scenario: Watchdog 正常停止
- **GIVEN** watchdog.ps1 正在運行
- **WHEN** 偵測到 sentinel 檔案 `<LOG_DIR>\.stop-watchdog` 存在
- **THEN** watchdog 結束迴圈，停止 Claude Code process 並退出
- **NOTE** uninstall.ps1 會先建立 sentinel 檔案，等待 watchdog 退出後再移除排程任務

### Requirement: 解除安裝

系統 SHALL 提供完整的解除安裝腳本。

#### Scenario: 乾淨移除
- **GIVEN** 服務已安裝
- **WHEN** 執行 uninstall 腳本
- **THEN** 停止服務、移除所有服務設定檔、不留殘餘

#### Scenario: 保留 Log
- **GIVEN** 服務已安裝且有 log 檔案
- **WHEN** 執行 uninstall 腳本
- **THEN** 預設保留 log 檔案，提示使用者可手動刪除

#### Scenario: Windows 安全停止
- **GIVEN** Windows watchdog 正在運行
- **WHEN** 執行 uninstall.ps1
- **THEN** 建立 sentinel 檔案 → 等待 watchdog 退出（最多 30 秒）→ 移除排程任務 → 刪除 sentinel 檔案

### Requirement: 冪等安裝

系統 SHALL 支援重複執行 setup 腳本。

#### Scenario: 重複安裝（更新設定）
- **GIVEN** 服務已安裝，使用者修改了 `config.env`
- **WHEN** 再次執行 setup 腳本
- **THEN** 安全覆蓋現有服務設定、重啟服務，不產生錯誤

#### Scenario: 首次安裝
- **GIVEN** 服務未安裝
- **WHEN** 執行 setup 腳本
- **THEN** 正常安裝並啟動（與重複安裝行為一致）

---

## Technical Design

### 設定檔 (`config.env`)

```env
CLAUDE_COMMAND="claude --channels plugin:telegram@claude-plugins-official"
CLAUDE_WORKING_DIR="$HOME/claude-workspace"
SERVICE_NAME="claude-code-always-on"
```

### Linux: systemd unit (由 setup.sh 用 heredoc 生成)

```ini
[Unit]
Description=Claude Code Always-On Service

[Service]
Type=simple
ExecStart=/bin/bash -c '<CLAUDE_COMMAND>'
WorkingDirectory=<CLAUDE_WORKING_DIR>
Restart=always
RestartSec=5
Environment=PATH=/usr/local/bin:/usr/bin:/bin:<NPM_GLOBAL_BIN>

[Install]
WantedBy=default.target
```

> **修正**: 移除 `After=network-online.target`，因為 user-level unit 無法依賴 system-level target。保活服務本身不強制依賴網路。

生成路徑：`~/.config/systemd/user/<SERVICE_NAME>.service`

### macOS: launchd plist (由 setup.sh 用 heredoc 生成)

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.<SERVICE_NAME></string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string><CLAUDE_COMMAND></string>
    </array>
    <key>WorkingDirectory</key>
    <string><CLAUDE_WORKING_DIR></string>
    <key>KeepAlive</key>
    <true/>
    <key>RunAtLoad</key>
    <true/>
    <key>ThrottleInterval</key>
    <integer>5</integer>
    <key>StandardOutPath</key>
    <string><HOME>/Library/Logs/claude-code/service.log</string>
    <key>StandardErrorPath</key>
    <string><HOME>/Library/Logs/claude-code/service.err.log</string>
</dict>
</plist>
```

> **修正 1**: 路徑改用 `$HOME` 展開後的完整路徑（如 `/Users/alberthsu/Library/Logs/...`），因為 launchd plist **不會展開 `~`**。
>
> **修正 2**: 新增 `ThrottleInterval=5`，對齊 Linux `RestartSec=5` 的行為。

生成路徑：`<HOME>/Library/LaunchAgents/com.<SERVICE_NAME>.plist`

### Windows: watchdog.ps1

```powershell
# 從 config.env 讀取設定
$sentinelFile = "$logDir\.stop-watchdog"

while (-not (Test-Path $sentinelFile)) {
    $process = Start-Process -FilePath "cmd" -ArgumentList "/c $claudeCommand" `
        -WorkingDirectory $workDir -Wait -PassThru -NoNewWindow
    $exitCode = $process.ExitCode
    Add-Content -Path "$logDir\service.log" `
        -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - Exit code: $exitCode, restarting in 5s..."
    Start-Sleep -Seconds 5
}

# Sentinel detected, clean exit
Remove-Item $sentinelFile -Force
```

Task Scheduler 觸發條件：At logon

### Setup 腳本流程

```
1. 檢查 config.env 存在
2. Source / 解析 config.env
3. 驗證 CLAUDE_COMMAND 和 CLAUDE_WORKING_DIR 非空
4. 偵測 claude 完整路徑 (which claude / Get-Command claude)
   → 找不到時顯示錯誤並提示安裝
5. 建立 log 目錄
6. 若服務已安裝 → 停止舊服務（冪等）
7. 用 heredoc 生成平台對應的服務設定檔
8. 註冊並啟動服務
9. (Linux) loginctl enable-linger
10. 顯示安裝結果
```

---

## Acceptance Criteria

- AC-1: 服務啟動後 `kill -9 <PID>` → 自動重啟（Linux 5s, macOS ≤10s, Windows 5s）
- AC-2: 系統重開機後服務自動啟動
- AC-3: `CLAUDE_COMMAND` 可配置任意 channel plugin
- AC-4: 不需 root/admin 權限即可安裝
- AC-5: uninstall 後無殘留服務設定
- AC-6: 重複執行 setup 可安全覆蓋設定
- AC-7: Windows watchdog 可透過 sentinel 檔案正常停止

---

## Test Plan

- [ ] Linux: `systemctl --user status $SERVICE_NAME` 顯示 active
- [ ] Linux: `kill -9 <PID>` 後 5 秒內 `status` 再次顯示 active
- [ ] macOS: `launchctl list | grep $SERVICE_NAME` 顯示已載入
- [ ] macOS: `kill <PID>` 後確認自動重啟（≤10 秒）
- [ ] Windows: `Get-ScheduledTask` 顯示 watchdog 任務存在
- [ ] Windows: 建立 sentinel 檔案後確認 watchdog 停止
- [ ] 各平台: uninstall 後確認服務設定已移除
- [ ] 各平台: 修改 config.env 後重新執行 setup → 確認服務以新設定運行

---

## Files Affected

| 檔案 | 動作 | 說明 |
|------|------|------|
| `config.env.example` | 新增 | 設定檔範本 |
| `.gitignore` | 新增 | 忽略 config.env 等使用者設定 |
| `linux/setup.sh` | 新增 | Linux 安裝腳本 |
| `linux/uninstall.sh` | 新增 | Linux 解除安裝腳本 |
| `macos/setup.sh` | 新增 | macOS 安裝腳本 |
| `macos/uninstall.sh` | 新增 | macOS 解除安裝腳本 |
| `windows/setup.ps1` | 新增 | Windows 安裝腳本 |
| `windows/uninstall.ps1` | 新增 | Windows 解除安裝腳本 |
| `windows/watchdog.ps1` | 新增 | Windows 保活迴圈（含 sentinel 停止機制） |
