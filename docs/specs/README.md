# 規格文件索引

## 初版規格

| ID | 名稱 | 優先序 | 狀態 | 需求參照 |
|----|------|:---:|:---:|----------|
| [SPEC-001](SPEC-001-always-on-service.md) | 持續在線服務 | P0 | **Approved** | REQ-001 |
| [SPEC-002](SPEC-002-auto-update.md) | 自動更新 | P0 | **Approved** | REQ-002, REQ-003, REQ-005 |
| [SPEC-003](SPEC-003-status-cli.md) | 狀態面板 CLI | P1 | **Approved** | REQ-004 |

> **合併說明**: REQ-003（版本鎖定）和 REQ-005（Dry-run）的技術設計整合至 SPEC-002，
> 因為它們都是更新腳本的內部邏輯，不需獨立規格。

## 統一術語

| 術語 | 定義 | 適用範圍 |
|------|------|----------|
| `SERVICE_NAME` | config.env 中的服務名稱 | 全平台 |
| `SERVICE_LABEL` | `com.${SERVICE_NAME}` | macOS launchd 專用 |
| `UPDATER_LABEL` | `com.${SERVICE_NAME}-updater` | macOS launchd 更新排程 |

## 依賴關係

```
SPEC-001 (保活服務)
    ↑ 重啟時需要
SPEC-002 (自動更新)
    ↑ 讀取服務狀態 + 更新 log
SPEC-003 (狀態面板)
```

## 實作順序

1. **SPEC-001** — 保活服務（基礎設施，其他功能依賴它）
2. **SPEC-002** — 自動更新（核心功能）
3. **SPEC-003** — 狀態面板（輔助工具）

## 狀態流程

```
Draft → Review → Approved → Implemented → Archived
```

## 審查記錄

### 2026-03-30 初次審查

已修正 13 項問題：

| # | 嚴重度 | 修正內容 |
|---|:---:|----------|
| 1 | 🔴 | SPEC-002: `version_gt()` 改用純 bash，不依賴 `sort -V` |
| 2 | 🔴 | SPEC-001: macOS plist 路徑改用 `$HOME` 展開的完整路徑 |
| 3 | 🔴 | SPEC-001: 新增 launchd `ThrottleInterval` 設定和平台差異說明 |
| 4 | 🔴 | SPEC-002: 新增 `claude` 不在 PATH 時的 fallback 機制 |
| 5 | 🟡 | SPEC-001: 移除 `After=network-online.target` |
| 6 | 🟡 | SPEC-001: Windows watchdog 新增 sentinel 停止機制 |
| 7 | 🟡 | SPEC-002: Log 輪替移到腳本開頭 |
| 8 | 🟡 | SPEC-002: 新增 PIN_VERSION 指定不存在版本的 scenario |
| 9 | 🟡 | SPEC-003: 新增 Windows `status.ps1` 支援 |
| 10 | 🟢 | SPEC-001: 新增重複 setup 冪等 scenario |
| 11 | 🟢 | SPEC-002: 明確 `claude --version` 解析方式 (grep -oE) |
| 12 | 🟢 | ALL: 統一 SERVICE_NAME / SERVICE_LABEL / UPDATER_LABEL 術語 |
| 13 | 🟢 | SPEC-001: Files Affected 加入 `.gitignore` |
