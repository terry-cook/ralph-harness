# PRD: [Feature Name]

<!--
  ═══════════════════════════════════════════════════════════════════════
  HOW TO USE THIS TEMPLATE

  方式 A：直接填写 — 用编辑器打开此文件，逐段填写，保存到 tasks/prd-<feature>.md
  方式 B：让 Claude 帮你 — 复制 harness/prompts/generate-prd.md 的内容，
          粘贴到 Claude Code，Claude 会通过问答帮你填写
  方式 C：运行脚本  — bash harness/scripts/new-feature.sh <feature-name>
          自动创建 tasks/ 中的 PRD 文件并打开

  填写完成后，使用 harness/prompts/convert-to-prd-json.md 将其转为 prd.json
  ═══════════════════════════════════════════════════════════════════════
-->

## 1. Introduction / Overview

[Brief description of the feature and the problem it solves.]

## 2. Goal

[The single overarching objective. What does success look like?]

## 3. Success Criteria

- [ ] [Criterion 1: Objective, verifiable condition]
- [ ] [Criterion 2: e.g., All acceptance criteria pass]
- [ ] [Criterion 3: e.g., bash harness/init.sh exits 0]
- [ ] [Criterion 4: e.g., harness/clean-state-checklist.md all checks pass]

## 4. User Stories

<!--
  Each story MUST be small enough to complete in one iteration (~10-30 min).
  If you can't describe the change in 2-3 sentences, it's too big — split it.

  Right-sized:  "Add a database column and migration"
  Too big:      "Build the entire dashboard" → split into 3-5 stories
-->

### US-001: [Story Title]

**Description:** As a [user], I want [feature] so that [benefit].

**Acceptance Criteria:**
- [ ] [Specific, verifiable criterion]
- [ ] [Another criterion]
- [ ] Typecheck/lint passes
- [ ] Tests pass

### US-002: [Story Title]

**Description:** As a [user], I want [feature] so that [benefit].

**Acceptance Criteria:**
- [ ] [Specific, verifiable criterion]
- [ ] Typecheck/lint passes
- [ ] Tests pass

### US-003: [Story Title]

**Description:** As a [user], I want [feature] so that [benefit].

**Acceptance Criteria:**
- [ ] [Specific, verifiable criterion]
- [ ] Typecheck/lint passes
- [ ] Tests pass

<!-- Add more US-00N sections as needed -->

## 5. Functional Requirements

- FR-1: [The system must...]
- FR-2: [When a user clicks X, the system must...]

## 6. Non-Goals (Out of Scope)

- [What this feature will NOT include]

## 7. Technical Considerations

- [Known constraints or dependencies]
- [Integration points with existing systems]

## 8. Success Metrics

- [How will success be measured?]

## 9. Open Questions

- [Remaining questions or areas needing clarification]
