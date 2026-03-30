# REQ-004: 狀態面板 CLI (Status CLI)

> Priority: **P1** | Status: Draft | Created: 2026-03-30

## User Story

As a **Claude Code 使用者**,
I want **用一個指令就能查看服務狀態和更新歷史**,
So that **快速了解 Claude Code 是否正常運行、目前版本、上次更新結果**.

## Context

服務常駐後，使用者需要一個簡單的方式確認「一切正常」。
不同平台查狀態的方式不同（systemctl / launchctl / schtasks），
統一成一個 `status.sh` 降低認知負擔。

## Acceptance Criteria

- [ ] **AC-1**: Given 服務正在運行, when 執行 `status.sh`, then 顯示服務狀態為「Running」並顯示 PID
- [ ] **AC-2**: Given 服務未運行, when 執行 `status.sh`, then 顯示服務狀態為「Stopped」
- [ ] **AC-3**: Given Claude Code 已安裝, when 執行 `status.sh`, then 顯示目前版本號
- [ ] **AC-4**: Given 更新 log 存在, when 執行 `status.sh`, then 顯示上次更新檢查時間和結果
- [ ] **AC-5**: Given 更新 log 存在, when 執行 `status.sh --log [N]`, then 顯示最近 N 筆更新記錄（預設 5 筆）
- [ ] **AC-6**: Given 任一支援平台, when 執行 `status.sh`, then 自動偵測平台並使用對應指令查詢

## Output Example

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

## Out of Scope

- Windows 版 status 腳本（初版僅 macOS + Linux，Windows 使用者可用 Task Scheduler GUI）
- 即時監控 / 持續輸出（非 `watch` 模式）
- Web dashboard

## INVEST Check

| Criterion | ✓ | Note |
|-----------|---|------|
| Independent | ✓ | 唯讀工具，不影響其他功能 |
| Negotiable | ✓ | 輸出格式可調整 |
| Valuable | ✓ | 日常維運必備 |
| Estimable | ✓ | 單一腳本，約 80-120 行 |
| Small | ✓ | 可在單一迭代完成 |
| Testable | ✓ | 啟動/停止服務後檢查輸出是否正確 |
