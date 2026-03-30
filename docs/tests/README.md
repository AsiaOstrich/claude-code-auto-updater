# 測試工件索引

## ATDD 驗收測試表格

| 檔案 | 規格 | 測試案例數 | AC 覆蓋率 |
|------|------|:---:|:---:|
| [ATDD-SPEC-001](ATDD-SPEC-001-always-on-service.md) | 持續在線服務 | 16 | 7/7 (100%) |
| [ATDD-SPEC-002](ATDD-SPEC-002-auto-update.md) | 自動更新 | 21 | 10/10 (100%) |
| [ATDD-SPEC-003](ATDD-SPEC-003-status-cli.md) | 狀態面板 CLI | 11 | 7/7 (100%) |
| **合計** | | **48** | **24/24 (100%)** |

## 標籤說明

| 標籤 | 含義 |
|------|------|
| `[Source]` | 直接對應規格中的 Scenario |
| `[Derived]` | 從 Source 推導的邊界案例 |
| `[TODO]` | 需要人工實作為自動化測試 |

## 追溯鏈

```
REQ-00x (需求) → SPEC-00x (規格) → ATDD-SPEC-00x (驗收測試)
     ↓                ↓                     ↓
  User Story    Scenario/AC          Test Case T-00x-xx
```
