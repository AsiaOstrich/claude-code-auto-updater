# REQ-001: 持續在線服務 (Always-On Service)

> Priority: **P0** | Status: Draft | Created: 2026-03-30

## User Story

As a **Claude Code 使用者**,
I want **Claude Code process 在異常退出後自動重啟**,
So that **我的 Claude Code 服務能 24/7 持續在線，無需人工介入**.

## Context

使用者目前用 tmux 手動管理 Claude Code process，crash 後無人發現、無法自動恢復。
需要一個跨平台的 daemon 機制，利用各 OS 原生的服務管理工具。

## Acceptance Criteria

- [ ] **AC-1**: Given Claude Code process 正在運行, when process 異常退出 (exit code ≠ 0), then 系統在 5 秒內自動重啟 process
- [ ] **AC-2**: Given Claude Code process 正在運行, when process 被 kill signal 終止, then 系統自動重啟 process
- [ ] **AC-3**: Given 使用者執行 `setup.sh` (Linux/macOS) 或 `setup.ps1` (Windows), when `config.env` 已正確配置, then 服務被註冊並立即啟動
- [ ] **AC-4**: Given 服務已安裝, when 系統重新開機, then Claude Code 服務自動啟動（無需使用者登入，Linux 需 linger）
- [ ] **AC-5**: Given 使用者執行 `uninstall.sh` / `uninstall.ps1`, when 確認解除安裝, then 服務完全移除且不留殘餘
- [ ] **AC-6**: Given `CLAUDE_COMMAND` 設定為任意合法指令, when 服務啟動, then 使用該指令啟動 Claude Code（支援任何 channel plugin）
- [ ] **AC-7**: Given `CLAUDE_WORKING_DIR` 已設定, when 服務啟動, then Claude Code 在指定目錄下運行

## Platform-Specific Implementation

| 平台 | 保活機制 | 服務管理 |
|------|----------|----------|
| Linux | systemd `Restart=always`, `RestartSec=5` | `systemctl --user` (user-level, 不需 root) |
| macOS | launchd `KeepAlive=true`, `RunAtLoad=true` | `launchctl` (user agent) |
| Windows | `watchdog.ps1` 迴圈重啟 | Task Scheduler (logon trigger) |

## Out of Scope

- Graceful shutdown（Claude Code 無此 API）
- 多 Instance 支援（P3，未來版本）
- 遠端部署腳本（使用者自行 clone + 執行）

## INVEST Check

| Criterion | ✓ | Note |
|-----------|---|------|
| Independent | ✓ | 可獨立於更新功能開發 |
| Negotiable | ✓ | 重啟延遲、平台優先順序可調整 |
| Valuable | ✓ | 解決 24/7 在線的核心需求 |
| Estimable | ✓ | 每平台約 1-2 個腳本檔 |
| Small | ✓ | 可在單一迭代內完成 |
| Testable | ✓ | kill process 後觀察是否自動重啟 |
