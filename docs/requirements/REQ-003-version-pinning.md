# REQ-003: 版本鎖定 (Version Pinning)

> Priority: **P1** | Status: Draft | Created: 2026-03-30

## User Story

As a **Claude Code 使用者**,
I want **能鎖定特定版本或設定最大版本上限**,
So that **避免自動更新到不相容的大版本，確保服務穩定**.

## Context

自動更新雖然方便，但大版本升級可能引入 breaking changes。
使用者需要控制更新範圍，在穩定性與新功能之間取得平衡。

## Acceptance Criteria

- [ ] **AC-1**: Given `PIN_VERSION="1.0.20"` 已設定, when 更新腳本執行, then 只安裝指定版本，忽略更新的版本
- [ ] **AC-2**: Given `PIN_VERSION` 已設定且本機版本已匹配, when 更新腳本執行, then 不做任何安裝動作
- [ ] **AC-3**: Given `MAX_VERSION="2.0.0"` 已設定, when 最新版本 ≤ MAX_VERSION, then 正常更新
- [ ] **AC-4**: Given `MAX_VERSION="2.0.0"` 已設定, when 最新版本 > MAX_VERSION, then 跳過更新，log 記錄「版本 X.Y.Z 超過上限 2.0.0，已跳過」
- [ ] **AC-5**: Given `PIN_VERSION` 和 `MAX_VERSION` 同時設定, when 更新腳本執行, then `PIN_VERSION` 優先生效
- [ ] **AC-6**: Given 兩者皆未設定（預設）, when 更新腳本執行, then 自動更新到最新版本（原有行為）

## Config Fields

```env
# 鎖定特定版本（優先級最高）
PIN_VERSION="1.0.20"

# 設定版本上限（PIN_VERSION 未設定時生效）
MAX_VERSION="2.0.0"
```

## Out of Scope

- 語意化版本範圍（如 `^1.0.0` 或 `~1.0.20`）— 過於複雜
- 多頻道支援（stable/beta/canary）— 不做

## INVEST Check

| Criterion | ✓ | Note |
|-----------|---|------|
| Independent | ✓ | 在更新腳本內加入邏輯即可 |
| Negotiable | ✓ | 版本比對邏輯可調整 |
| Valuable | ✓ | 防止 breaking change 造成服務中斷 |
| Estimable | ✓ | 約 20-30 行版本比對邏輯 |
| Small | ✓ | 純邏輯，無新檔案 |
| Testable | ✓ | 設定 MAX_VERSION 後確認不超版 |
