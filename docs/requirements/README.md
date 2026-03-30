# 需求文件索引

## 初版（P0 + P1）

| ID | 名稱 | 優先序 | 狀態 |
|----|------|:---:|:---:|
| [REQ-001](REQ-001-always-on-service.md) | 持續在線服務 (Always-On Service) | P0 | Draft |
| [REQ-002](REQ-002-auto-update.md) | 自動更新 (Auto Update) | P0 | Draft |
| [REQ-003](REQ-003-version-pinning.md) | 版本鎖定 (Version Pinning) | P1 | Draft |
| [REQ-004](REQ-004-status-cli.md) | 狀態面板 CLI (Status CLI) | P1 | Draft |
| [REQ-005](REQ-005-dry-run.md) | Dry-Run 模式 | P1 | Draft |

## 未來版本

| ID | 名稱 | 優先序 | 備註 |
|----|------|:---:|------|
| REQ-006 | 更新回滾 (Rollback) | P2 | 新版啟動失敗自動回滾 |
| REQ-007 | Pre/Post 更新 Hook | P2 | 更新前後執行自訂腳本 |
| REQ-008 | 一鍵安裝腳本 | P3 | `curl \| sh` 自動偵測平台 |
| REQ-009 | 多 Instance 支援 | P3 | 多組 config 各自獨立運行 |

## 依賴關係

```
REQ-001 (保活) ←── REQ-002 (更新，需重啟服務)
                      ├── REQ-003 (版本鎖定，更新腳本內邏輯)
                      └── REQ-005 (Dry-run，更新腳本內 flag)
REQ-004 (狀態 CLI) ←── 讀取 REQ-001 服務狀態 + REQ-002 更新 log
```
