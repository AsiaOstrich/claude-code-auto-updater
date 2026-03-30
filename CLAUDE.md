# Claude Code 專案指南
# 由 Universal Dev Standards CLI 生成
# https://github.com/AsiaOstrich/universal-dev-standards

## 對話語言 / Conversation Language
所有回覆必須使用**繁體中文 (Traditional Chinese)**。
AI 助手應以繁體中文回覆使用者的問題與請求。

## 核心標準使用規則 / Core Standards Usage Rule
> 當驗證標準、檢查程式碼或執行任務時，**優先**讀取 `core/` 中的精簡規則（例如 `core/testing-standards.md`）。
> 只有在被明確要求提供教育內容、詳細解釋或教學時，才讀取 `core/guides/` 或 `methodologies/guides/`。
> 這確保了 Token 效率和上下文聚焦。

---

## 反幻覺協議
參考: .standards/anti-hallucination.md

### 實證分析
1. **讀取檔案**: 分析前必須先讀取檔案
2. **禁止猜測**: 不得猜測 API、類別名稱或函式庫版本
3. **明確不確定性**: 若未看過程式碼，需說明「我需要讀取 [檔案] 來確認」

### 來源標註
- 關於程式碼的每項事實陳述必須引用來源
- 格式: `[Source: Code] path/to/file:line`
- 外部文件: `[Source: External] http://url (存取日期: Date)`

### 確定性分類
使用標籤表示信心程度:
- `[確認]` - 已從程式碼/文件驗證
- `[推斷]` - 從證據邏輯推導
- `[假設]` - 合理猜測，需驗證
- `[未知]` - 無法確定

### 建議
提供選項時，必須明確標明「建議」選項並說明理由。

---

## Commit Message Standards | 提交訊息標準
Reference: .standards/commit-message.ai.yaml, .standards/options/bilingual.ai.yaml

### Format | 格式
```
<type>(<scope>): <English subject>. <Chinese subject>.

<English body>

<Chinese body>

<footer>
```

### Types | 類型
| Type | EN Description | 中文說明 | Example |
|------|----------------|----------|---------|
| `feat` | New feature | 新功能 | feat(auth): Add login form. 新增登入表單. |
| `fix` | Bug fix | 錯誤修正 | fix(api): Fix null pointer. 修正空指標. |
| `docs` | Documentation | 文件更新 | docs(readme): Update guide. 更新指南. |
| `style` | Formatting | 格式調整 | style(lint): Fix indent. 修正縮排. |
| `refactor` | Code restructure | 程式碼重構 | refactor(user): Extract logic. 抽取邏輯. |
| `test` | Tests | 測試相關 | test(cart): Add tests. 新增測試. |
| `chore` | Maintenance | 維護任務 | chore(deps): Update deps. 更新套件. |
| `perf` | Performance | 效能改善 | perf(query): Optimize DB. 優化資料庫. |
| `ci` | CI/CD changes | 持續整合 | ci(github): Add deploy. 新增部署. |

### Rules | 規則
- Subject line: max 72 characters | 主題行: 最多 72 字元
- Use imperative mood | 使用祈使語氣
- Body: MUST include both English and Chinese, English first | 本文: 必須雙語，英文在前中文在後
- NEVER mix languages in one paragraph | 禁止同段落混合語言

---

## 程式碼審查清單
參考: .standards/checkin-standards.md

### 每次提交前
1. **建置驗證**
   - [ ] 程式碼編譯成功
   - [ ] 所有相依套件已滿足

2. **測試驗證**
   - [ ] 所有現有測試通過
   - [ ] 新程式碼有對應測試
   - [ ] 測試覆蓋率未下降

3. **程式碼品質**
   - [ ] 遵循編碼標準
   - [ ] 無寫死的密鑰
   - [ ] 無安全漏洞

4. **文件**
   - [ ] API 文件已更新（如適用）
   - [ ] 使用者可見變更已更新 CHANGELOG

### 禁止提交情況
- 建置有錯誤
- 測試失敗
- 包含除錯程式碼（console.log 等）

---

<!-- UDS:STANDARDS:START -->
<!-- WARNING: This block is managed by UDS (universal-dev-standards). DO NOT manually edit. Use 'npx uds install' or 'npx uds update' to modify. -->
## 提交訊息語言
使用**雙語**格式撰寫提交訊息（英文 + 繁體中文）。
格式：`<type>(<scope>): <English>. <中文>.`
本文必須雙語：英文在前 → 空行 → 中文在後。禁止混合語言。

## Standards Compliance Instructions

**MUST follow** (每次都要遵守):
| Task | Standard | When |
|------|----------|------|
| Writing commits | [commit-message.ai.yaml](.standards/commit-message.ai.yaml) | Every commit |
| Workflow gates | [workflow-enforcement.ai.yaml](.standards/workflow-enforcement.ai.yaml) | Before any workflow phase |
| Project context | [project-context-memory.ai.yaml](.standards/project-context-memory.ai.yaml) | Planning & Coding |

**SHOULD follow** (相關任務時參考):
| Task | Standard | When |
|------|----------|------|
| Git workflow | [git-workflow.ai.yaml](.standards/git-workflow.ai.yaml) | Branch/merge decisions |
| Writing tests | [testing.ai.yaml](.standards/testing.ai.yaml) | When creating tests |
| Developer memory | [developer-memory.ai.yaml](.standards/developer-memory.ai.yaml) | Always (protocol) |


## Installed Standards Index

本專案採用 UDS 標準。所有規範位於 `.standards/`：

### Core (63 standards)
- `anti-hallucination.ai.yaml` - anti-hallucination.ai.yaml
- `ai-friendly-architecture.ai.yaml` - ai-friendly-architecture.ai.yaml
- `commit-message.ai.yaml` - 提交訊息格式
- `bilingual.ai.yaml` - bilingual.ai.yaml
- `checkin-standards.ai.yaml` - checkin-standards.ai.yaml
- `deployment-standards.ai.yaml` - deployment-standards.ai.yaml
- `api-design-standards.ai.yaml` - api-design-standards.ai.yaml
- `database-standards.ai.yaml` - database-standards.ai.yaml
- `spec-driven-development.ai.yaml` - spec-driven-development.ai.yaml
- `code-review.ai.yaml` - code-review.ai.yaml
- `git-workflow.ai.yaml` - Git 工作流程
- `github-flow.ai.yaml` - github-flow.ai.yaml
- `squash-merge.ai.yaml` - squash-merge.ai.yaml
- `versioning.ai.yaml` - versioning.ai.yaml
- `changelog.ai.yaml` - changelog.ai.yaml
- `test-governance.ai.yaml` - test-governance.ai.yaml
- `structured-task-definition.ai.yaml` - structured-task-definition.ai.yaml
- `workflow-state-protocol.ai.yaml` - workflow-state-protocol.ai.yaml
- `workflow-enforcement.ai.yaml` - 工作流程強制執行
- `testing.ai.yaml` - 測試標準
- `unit-testing.ai.yaml` - unit-testing.ai.yaml
- `integration-testing.ai.yaml` - integration-testing.ai.yaml
- `system-testing.ai.yaml` - system-testing.ai.yaml
- `e2e-testing.ai.yaml` - e2e-testing.ai.yaml
- `documentation-structure.ai.yaml` - documentation-structure.ai.yaml
- `documentation-lifecycle.ai.yaml` - documentation-lifecycle.ai.yaml
- `documentation-writing-standards.ai.yaml` - documentation-writing-standards.ai.yaml
- `ai-instruction-standards.ai.yaml` - ai-instruction-standards.ai.yaml
- `project-structure.ai.yaml` - project-structure.ai.yaml
- `error-codes.ai.yaml` - error-codes.ai.yaml
- `logging.ai.yaml` - logging.ai.yaml
- `test-completeness-dimensions.ai.yaml` - test-completeness-dimensions.ai.yaml
- `test-driven-development.ai.yaml` - test-driven-development.ai.yaml
- `behavior-driven-development.ai.yaml` - behavior-driven-development.ai.yaml
- `acceptance-test-driven-development.ai.yaml` - acceptance-test-driven-development.ai.yaml
- `reverse-engineering-standards.ai.yaml` - reverse-engineering-standards.ai.yaml
- `forward-derivation-standards.ai.yaml` - forward-derivation-standards.ai.yaml
- `ai-agreement-standards.ai.yaml` - ai-agreement-standards.ai.yaml
- `ai-command-behavior.ai.yaml` - ai-command-behavior.ai.yaml
- `ai-response-navigation.ai.yaml` - ai-response-navigation.ai.yaml
- `virtual-organization-standards.ai.yaml` - virtual-organization-standards.ai.yaml
- `refactoring-standards.ai.yaml` - refactoring-standards.ai.yaml
- `requirement-engineering.ai.yaml` - requirement-engineering.ai.yaml
- `security-standards.ai.yaml` - security-standards.ai.yaml
- `performance-standards.ai.yaml` - performance-standards.ai.yaml
- `accessibility-standards.ai.yaml` - accessibility-standards.ai.yaml
- `developer-memory.ai.yaml` - 開發者持久記憶
- `project-context-memory.ai.yaml` - 專案情境記憶
- `context-aware-loading.ai.yaml` - context-aware-loading.ai.yaml
- `requirement-checklist.md` - requirement-checklist.md
- `requirement-template.md` - requirement-template.md
- `requirement-document-template.md` - requirement-document-template.md
- `pipeline-integration-standards.ai.yaml` - pipeline-integration-standards.ai.yaml
- `acceptance-criteria-traceability.ai.yaml` - acceptance-criteria-traceability.ai.yaml
- `change-batching-standards.ai.yaml` - change-batching-standards.ai.yaml
- `systematic-debugging.ai.yaml` - systematic-debugging.ai.yaml
- `agent-dispatch.ai.yaml` - agent-dispatch.ai.yaml
- `model-selection.ai.yaml` - model-selection.ai.yaml
- `git-worktree.ai.yaml` - git-worktree.ai.yaml
- `branch-completion.ai.yaml` - branch-completion.ai.yaml
- `verification-evidence.ai.yaml` - verification-evidence.ai.yaml
- `adr-standards.ai.yaml` - adr-standards.ai.yaml
- `retrospective-standards.ai.yaml` - retrospective-standards.ai.yaml

<!-- UDS:STANDARDS:END -->

---

## Workflow Enforcement Gates / 工作流程強制閘門

**CRITICAL**: Before executing any workflow phase command, you MUST check prerequisites.
**關鍵規則**：在執行任何工作流程階段命令前，你必須檢查前置條件。

### Session Start Protocol / Session 啟動協議
At session start, check for active workflows:
```bash
ls .workflow-state/*.yaml 2>/dev/null
```
If active workflows found → inform user and offer to resume.

### Phase Gates / 階段閘門
| Workflow | Phase | Prerequisite | On Failure |
|---------|-------|-------------|------------|
| SDD | implement | Spec status = Approved | → `/sdd approve` |
| SDD | verify | All ACs have code + tests | → `/sdd implement` |
| TDD | GREEN | Failing test exists | → Stay in RED |
| TDD | REFACTOR | All tests passing | → Stay in GREEN |
| BDD | AUTOMATION | `.feature` file exists | → FORMULATION |
| Commit | feat/fix | Check active specs | → Suggest `Refs: SPEC-XXX` |

Reference: `.standards/workflow-enforcement.ai.yaml`

---
