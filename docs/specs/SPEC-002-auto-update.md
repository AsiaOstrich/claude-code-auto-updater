# [SPEC-002] Feature: Auto Update (自動更新)

> Status: **Approved** | Priority: P0 | Refs: REQ-002, REQ-003, REQ-005 | Created: 2026-03-30 | Approved: 2026-03-30

## Overview

每日定時檢查 `@anthropic-ai/claude-code` 新版本，有更新則安裝並重啟服務。
包含版本鎖定（REQ-003）和 dry-run 模式（REQ-005）。

## Motivation

Claude Code 更新頻繁，手動追蹤版本耗時且容易遺漏。
自動更新確保使用者永遠使用最新（或鎖定的）版本。

## Terminology

沿用 SPEC-001 定義：`SERVICE_NAME`、`SERVICE_LABEL`。

---

## Requirements

### Requirement: 版本檢查

系統 SHALL 使用 `npm view` 查詢最新版本，而非直接 `npm update`。

#### Scenario: 有新版本
- **GIVEN** 本機版本為 1.0.20
- **WHEN** `npm view @anthropic-ai/claude-code version` 回傳 1.0.21
- **THEN** 執行 `npm install -g @anthropic-ai/claude-code@1.0.21`

#### Scenario: 已是最新
- **GIVEN** 本機版本為 1.0.21
- **WHEN** `npm view` 回傳 1.0.21
- **THEN** 不執行安裝，log 記錄「無需更新」

#### Scenario: npm 網路錯誤
- **GIVEN** npm registry 無法連線
- **WHEN** `npm view` 失敗
- **THEN** 重試 1 次；仍失敗則 log 記錄錯誤並結束

#### Scenario: claude 指令不在 PATH
- **GIVEN** `claude` 不在當前 PATH 環境中
- **WHEN** 更新腳本執行
- **THEN** 嘗試使用 setup 時記錄的完整路徑（`<LOG_DIR>/claude-path`）；若仍找不到，log 記錄「claude not found」並結束
- **NOTE** 排程環境（systemd timer / launchd / Task Scheduler）的 PATH 通常比互動 shell 更受限，因此 setup 腳本會將 `which claude` 結果寫入 `claude-path` 檔案供排程使用。

### Requirement: 版本解析

系統 SHALL 正確解析 `claude --version` 的輸出。

#### Scenario: 標準輸出格式
- **GIVEN** `claude --version` 輸出 `1.0.21` 或 `Claude Code v1.0.21` 等格式
- **WHEN** 更新腳本解析版本
- **THEN** 提取純數字版本號 `1.0.21`
- **實作**: `claude --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+'`

### Requirement: 版本比對

系統 SHALL 使用跨平台相容的版本比對方式。

#### Scenario: 版本比較
- **GIVEN** 兩個 semver 版本字串
- **WHEN** 需要判斷大小
- **THEN** 使用純 bash/awk 逐段比較（major.minor.patch），不依賴 `sort -V`
- **NOTE** macOS 預設的 BSD sort 不支援 `-V` flag，必須避免使用。

### Requirement: 版本鎖定 (PIN_VERSION)

系統 SHALL 支援鎖定到特定版本。

#### Scenario: 鎖定版本且需安裝
- **GIVEN** `PIN_VERSION="1.0.20"` 且本機版本為 1.0.18
- **WHEN** 更新腳本執行
- **THEN** 安裝 `@anthropic-ai/claude-code@1.0.20`，忽略更新的版本

#### Scenario: 鎖定版本且已匹配
- **GIVEN** `PIN_VERSION="1.0.20"` 且本機版本為 1.0.20
- **WHEN** 更新腳本執行
- **THEN** 不做任何安裝動作

#### Scenario: 鎖定版本不存在
- **GIVEN** `PIN_VERSION="99.99.99"`（不存在的版本）
- **WHEN** 更新腳本執行
- **THEN** `npm install` 失敗 → log 記錄「指定版本 99.99.99 不存在」→ 保持現有版本不變

### Requirement: 版本上限 (MAX_VERSION)

系統 SHALL 支援設定版本上限。

#### Scenario: 最新版未超過上限
- **GIVEN** `MAX_VERSION="2.0.0"` 且最新版為 1.9.5
- **WHEN** 更新腳本執行
- **THEN** 正常更新到 1.9.5

#### Scenario: 最新版超過上限
- **GIVEN** `MAX_VERSION="2.0.0"` 且最新版為 2.1.0
- **WHEN** 更新腳本執行
- **THEN** 跳過更新，log 記錄「版本 2.1.0 超過上限 2.0.0，已跳過」

#### Scenario: PIN 與 MAX 同時設定
- **GIVEN** `PIN_VERSION="1.0.20"` 且 `MAX_VERSION="2.0.0"` 同時設定
- **WHEN** 更新腳本執行
- **THEN** `PIN_VERSION` 優先生效，忽略 `MAX_VERSION`

### Requirement: Dry-Run 模式

系統 SHALL 支援 `--dry-run` flag，僅查詢不安裝。

#### Scenario: Dry-run 有新版
- **GIVEN** 執行 `update-claude.sh --dry-run`
- **WHEN** 有新版本可用
- **THEN** 輸出「新版本 X.Y.Z 可用（目前 A.B.C）」，不執行安裝、不重啟、不寫 log

#### Scenario: Dry-run 已最新
- **GIVEN** 執行 `update-claude.sh --dry-run`
- **WHEN** 已是最新版本
- **THEN** 輸出「已是最新版本 A.B.C」

### Requirement: 更新後重啟

系統 SHALL 在安裝新版本後自動重啟 Claude Code 服務。

#### Scenario: Linux 重啟
- **GIVEN** 版本已更新且平台為 Linux
- **WHEN** 安裝完成
- **THEN** 執行 `systemctl --user restart $SERVICE_NAME`

#### Scenario: macOS 重啟
- **GIVEN** 版本已更新且平台為 macOS
- **WHEN** 安裝完成
- **THEN** 執行 `launchctl kickstart -k "gui/$(id -u)/com.${SERVICE_NAME}"`

#### Scenario: Windows 重啟
- **GIVEN** 版本已更新且平台為 Windows
- **WHEN** 安裝完成
- **THEN** 建立 sentinel 檔案觸發 watchdog 重啟（watchdog 偵測後會清除 sentinel 並重新啟動 claude process）

### Requirement: Log 記錄與輪替

系統 SHALL 記錄每次更新檢查的結果，並自動清理過期 log。

#### Scenario: 更新成功 log
- **GIVEN** 更新從 1.0.20 到 1.0.21 成功
- **WHEN** 更新完成
- **THEN** log 記錄 `[2026-03-30 04:00:15] Updated: 1.0.20 → 1.0.21, service restarted`

#### Scenario: 無需更新 log
- **GIVEN** 已是最新版本 1.0.21
- **WHEN** 檢查完成
- **THEN** log 記錄 `[2026-03-30 04:00:03] No update needed: 1.0.21 is current`

#### Scenario: Log 輪替
- **GIVEN** `LOG_RETENTION_DAYS=30`
- **WHEN** 更新腳本啟動（在版本檢查之前）
- **THEN** 刪除超過 30 天的 log 檔案
- **NOTE** 輪替在腳本**開頭**執行，確保即使後續更新步驟失敗也能清理。

### Requirement: 定時排程

系統 SHALL 在每日指定時間自動觸發更新檢查。

#### Scenario: Linux 排程
- **GIVEN** `UPDATE_HOUR=4` 且 systemd timer 已啟用
- **WHEN** 系統時間達到 04:00
- **THEN** 觸發更新腳本

#### Scenario: 錯過排程時間 (Linux)
- **GIVEN** systemd timer 設定 `Persistent=true`
- **WHEN** 04:00 時機器處於關機狀態，06:00 開機
- **THEN** 開機後立即觸發一次更新檢查

---

## Technical Design

### 更新腳本流程 (`scripts/update-claude.sh`)

```bash
#!/usr/bin/env bash
set -euo pipefail

# 1. 解析參數 (--dry-run)
# 2. 定位並 source config.env
# 3. 設定 log 路徑（依平台）
# 4. *** Log 輪替（在此處，確保即使後續失敗也能清理）***
# 5. 找到 claude 路徑（先 which，再 fallback 到 claude-path 檔案）
# 6. 取得本機版本: $CLAUDE_BIN --version | grep -oE '[0-9]+\.[0-9]+\.[0-9]+'
# 7. 版本決策:
#    - PIN_VERSION 有值 → target = PIN_VERSION
#    - 否則 → npm view 查最新版（失敗重試 1 次），檢查 MAX_VERSION
# 8. 比對版本:
#    - 相同 → log "無需更新" → 結束
#    - dry-run → 輸出資訊 → 結束（不寫 log）
#    - 不同 → 安裝 → 確認安裝成功 → 重啟 → log
```

### 版本比對函式（跨平台相容）

```bash
# 純 bash 版本比對，不依賴 sort -V（macOS BSD sort 不支援）
version_gt() {
    # 回傳 0 = $1 > $2, 1 = otherwise
    local IFS=.
    local i v1=($1) v2=($2)
    for ((i = 0; i < ${#v1[@]} || i < ${#v2[@]}; i++)); do
        local n1=${v1[i]:-0}
        local n2=${v2[i]:-0}
        if ((n1 > n2)); then return 0; fi
        if ((n1 < n2)); then return 1; fi
    done
    return 1  # equal
}
```

### claude 路徑解析

```bash
find_claude() {
    # 1. 嘗試 PATH 中的 claude
    if command -v claude &>/dev/null; then
        command -v claude
        return 0
    fi
    # 2. Fallback: setup 時記錄的路徑
    local saved_path="$LOG_DIR/claude-path"
    if [[ -f "$saved_path" ]] && [[ -x "$(cat "$saved_path")" ]]; then
        cat "$saved_path"
        return 0
    fi
    # 3. 找不到
    return 1
}
```

### 平台偵測與重啟

```bash
restart_service() {
    case "$(uname -s)" in
        Linux*)
            systemctl --user restart "$SERVICE_NAME"
            ;;
        Darwin*)
            launchctl kickstart -k "gui/$(id -u)/com.${SERVICE_NAME}"
            ;;
    esac
}
```

### Windows 更新腳本 (`scripts/update-claude.ps1`)

與 shell 版相同邏輯，使用 PowerShell 實作：
- 版本解析：`(claude --version) -match '(\d+\.\d+\.\d+)'`
- `npm view @anthropic-ai/claude-code version` 查最新版
- `npm install -g @anthropic-ai/claude-code@$version` 安裝
- 建立 sentinel 檔案觸發 watchdog 重啟
- 支援 `-DryRun` switch
- 版本比對使用 `[System.Version]` 型別

### 排程設定（由 setup 腳本生成）

**Linux systemd timer:**
```ini
[Unit]
Description=Claude Code Update Timer

[Timer]
OnCalendar=*-*-* <UPDATE_HOUR>:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

**Linux systemd updater service:**
```ini
[Unit]
Description=Claude Code Updater

[Service]
Type=oneshot
ExecStart=/bin/bash <SCRIPT_DIR>/update-claude.sh
Environment=PATH=/usr/local/bin:/usr/bin:/bin:<NPM_GLOBAL_BIN>
```

**macOS launchd updater plist:**
```xml
<key>Label</key>
<string>com.<SERVICE_NAME>-updater</string>
<key>ProgramArguments</key>
<array>
    <string>/bin/bash</string>
    <string><SCRIPT_DIR>/update-claude.sh</string>
</array>
<key>StartCalendarInterval</key>
<dict>
    <key>Hour</key>
    <integer><UPDATE_HOUR></integer>
    <key>Minute</key>
    <integer>0</integer>
</dict>
<key>StandardOutPath</key>
<string><HOME>/Library/Logs/claude-code/updater-stdout.log</string>
<key>StandardErrorPath</key>
<string><HOME>/Library/Logs/claude-code/updater-stderr.log</string>
```

### Log 格式

```
[YYYY-MM-DD HH:MM:SS] <MESSAGE>
```

Log 檔案路徑：
| 平台 | 路徑 |
|------|------|
| Linux | `~/.local/share/claude-code/logs/updater.log` |
| macOS | `$HOME/Library/Logs/claude-code/updater.log` |
| Windows | `%LOCALAPPDATA%\claude-code\logs\updater.log` |

---

## Acceptance Criteria

- AC-1: 每日 `UPDATE_HOUR` 自動觸發更新檢查
- AC-2: 有新版時安裝並重啟，版本號確實變更
- AC-3: 無新版時不做安裝，log 記錄「無需更新」
- AC-4: `PIN_VERSION` 生效時只安裝指定版本
- AC-5: `MAX_VERSION` 生效時不超版
- AC-6: `--dry-run` 不修改任何狀態
- AC-7: npm 失敗重試 1 次
- AC-8: 過期 log 被自動清理（在腳本開頭執行）
- AC-9: `claude` 不在 PATH 時 fallback 到記錄的路徑
- AC-10: `PIN_VERSION` 指定不存在版本時，保持現有版本不變

---

## Test Plan

- [ ] 降版後手動觸發腳本 → 確認更新到最新
- [ ] 已是最新時觸發 → 確認不做安裝
- [ ] 設定 `PIN_VERSION` → 確認只安裝指定版本
- [ ] 設定 `PIN_VERSION` 為不存在版本 → 確認保持現有版本且 log 記錄錯誤
- [ ] 設定 `MAX_VERSION` 低於最新版 → 確認跳過
- [ ] `--dry-run` → 確認無安裝、無重啟、無 log
- [ ] 斷網觸發 → 確認重試 1 次後寫錯誤 log
- [ ] 設定 `LOG_RETENTION_DAYS=0` → 確認舊 log 被清理
- [ ] Linux timer: `systemctl --user list-timers` 顯示下次觸發時間
- [ ] 版本比對: 確認 `1.9.5 < 1.10.0 < 2.0.0` 排序正確（不依賴 sort -V）
- [ ] 移除 claude 從 PATH → 確認 fallback 到 claude-path 檔案

---

## Files Affected

| 檔案 | 動作 | 說明 |
|------|------|------|
| `scripts/update-claude.sh` | 新增 | macOS + Linux 共用更新腳本 |
| `scripts/update-claude.ps1` | 新增 | Windows 更新腳本 |
| `config.env.example` | 修改 | 新增 PIN_VERSION, MAX_VERSION 欄位 |
| `linux/setup.sh` | 修改 | 生成 timer + updater service，記錄 claude 路徑 |
| `macos/setup.sh` | 修改 | 生成 updater plist，記錄 claude 路徑 |
| `windows/setup.ps1` | 修改 | 註冊 updater scheduled task，記錄 claude 路徑 |
