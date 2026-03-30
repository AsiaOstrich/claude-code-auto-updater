# REQ-002: 自動更新 (Auto Update)

> Priority: **P0** | Status: Draft | Created: 2026-03-30

## User Story

As a **Claude Code 使用者**,
I want **系統每日自動檢查並安裝 Claude Code 新版本**,
So that **我永遠使用最新版本，無需手動執行 npm update**.

## Context

Claude Code 更新頻繁，手動追蹤版本耗時。需要一個定時更新機制，
先查詢最新版本再決定是否安裝，避免不必要的 npm 操作。

## Acceptance Criteria

- [ ] **AC-1**: Given 更新排程已啟用, when 到達 `UPDATE_HOUR` 設定的時間, then 自動執行更新檢查
- [ ] **AC-2**: Given 有新版本可用, when 更新腳本執行, then 安裝新版本並重啟 Claude Code 服務
- [ ] **AC-3**: Given 目前已是最新版本, when 更新腳本執行, then 不做任何安裝動作，僅寫入 log
- [ ] **AC-4**: Given npm 網路錯誤, when 第一次更新失敗, then 重試 1 次；仍失敗則寫入錯誤 log 並跳過
- [ ] **AC-5**: Given 更新完成（無論成功或跳過）, when 腳本結束, then log 記錄包含：時間戳、舊版本、新版本（或「無需更新」）
- [ ] **AC-6**: Given `LOG_RETENTION_DAYS` 已設定, when 更新腳本執行, then 自動清理超過保留天數的舊 log 檔案

## Update Flow

```
排程觸發 → npm view 查最新版 → 比對本機版本
  → 相同：log "無需更新" → 結束
  → 不同：npm install -g → 確認安裝成功
    → 成功：重啟服務 → log "已更新"
    → 失敗：重試 1 次 → 仍失敗 → log "更新失敗"
```

## Platform-Specific Scheduling

| 平台 | 排程機制 |
|------|----------|
| Linux | systemd timer (`OnCalendar=*-*-* UPDATE_HOUR:00:00`, `Persistent=true`) |
| macOS | launchd `StartCalendarInterval` |
| Windows | Task Scheduler daily trigger |

## Out of Scope

- 更新通知推送（僅寫 log）
- 更新回滾（P2，REQ-005）
- 更新頻道選擇 stable/beta（不做）

## INVEST Check

| Criterion | ✓ | Note |
|-----------|---|------|
| Independent | ✓ | 可獨立於保活服務測試（手動觸發腳本） |
| Negotiable | ✓ | 更新時間、重試次數可調整 |
| Valuable | ✓ | 免除手動更新負擔 |
| Estimable | ✓ | 一個 shell 腳本 + 一個 PowerShell 腳本 |
| Small | ✓ | 核心邏輯 < 100 行 |
| Testable | ✓ | 降版後觸發腳本，觀察是否更新 |
