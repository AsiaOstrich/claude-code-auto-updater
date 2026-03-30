# REQ-005: Dry-Run 模式

> Priority: **P1** | Status: Draft | Created: 2026-03-30

## User Story

As a **Claude Code 使用者**,
I want **在不實際安裝的情況下檢查是否有新版本**,
So that **我能先確認更新內容，再決定是否手動觸發更新**.

## Context

有時使用者想知道「有沒有新版」但不想立刻更新（例如正在處理重要工作）。
Dry-run 模式讓更新腳本只做版本查詢，不執行任何變更。

## Acceptance Criteria

- [ ] **AC-1**: Given 執行 `update-claude.sh --dry-run`, when 有新版本可用, then 輸出「新版本 X.Y.Z 可用（目前 A.B.C）」且不執行安裝
- [ ] **AC-2**: Given 執行 `update-claude.sh --dry-run`, when 已是最新版本, then 輸出「已是最新版本 A.B.C」
- [ ] **AC-3**: Given 執行 `update-claude.sh --dry-run`, when 版本鎖定生效, then 輸出鎖定資訊（如「PIN_VERSION=1.0.20，目前 1.0.20，無需動作」）
- [ ] **AC-4**: Given 執行 `update-claude.sh --dry-run`, when 執行完畢, then 不修改任何檔案、不重啟服務、不寫入更新 log
- [ ] **AC-5**: Given 執行 `update-claude.ps1 -DryRun`, when Windows 平台, then 行為與 shell 版一致

## Usage

```bash
# macOS / Linux
./scripts/update-claude.sh --dry-run

# Windows PowerShell
.\scripts\update-claude.ps1 -DryRun
```

## Out of Scope

- 顯示 changelog / release notes（需額外 API 呼叫）

## INVEST Check

| Criterion | ✓ | Note |
|-----------|---|------|
| Independent | ✓ | 在更新腳本內加一個 flag 判斷 |
| Negotiable | ✓ | 輸出格式可調整 |
| Valuable | ✓ | 讓使用者掌控更新時機 |
| Estimable | ✓ | 約 10 行條件判斷 |
| Small | ✓ | 極小改動 |
| Testable | ✓ | 執行後確認版本未變、服務未重啟 |
