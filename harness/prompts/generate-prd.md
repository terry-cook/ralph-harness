# Generate PRD Prompt

Copy everything below this line and paste it into Claude Code to
generate a Product Requirements Document for your feature.

---

You are helping me create a Product Requirements Document (PRD).

## Step 1: Ask Clarifying Questions

First, ask me 3-5 questions about my feature. Format each question with
lettered options (A, B, C, D) so I can answer quickly (e.g., "1A, 2B, 3C").

Focus on:
- **Problem/Goal:** What problem does this solve?
- **Core Functionality:** What are the key actions?
- **Scope/Boundaries:** What should it NOT do?
- **Success Criteria:** How do we know it's done?

## Step 2: Generate PRD

After I answer, generate a PRD using this exact structure and save it to
`tasks/prd-[feature-name].md`:

```markdown
# PRD: [Feature Name]

## 1. Introduction / Overview
[Brief description of the feature and the problem it solves.]

## 2. Goal
[The single overarching objective. What does success look like?]

## 3. Success Criteria
- [ ] [Criterion 1: Objective, verifiable condition]
- [ ] [Criterion 2: All acceptance criteria pass]
- [ ] [Criterion 3: bash harness/init.sh exits 0]
- [ ] [Criterion 4: harness/clean-state-checklist.md all checks pass]

## 4. User Stories

### US-001: [Story Title]
**Description:** As a [user], I want [feature] so that [benefit].
**Acceptance Criteria:**
- [ ] [Specific, verifiable criterion]
- [ ] Typecheck/lint passes
- [ ] Tests pass

[More US-00N sections...]

## 5. Functional Requirements
- FR-1: [The system must...]

## 6. Non-Goals (Out of Scope)
- [What this feature will NOT include]

## 7. Technical Considerations
- [Known constraints or dependencies]

## 8. Success Metrics
- [How will success be measured?]

## 9. Open Questions
- [Remaining questions]
```

## Story Sizing Rules (Critical)

- Each story MUST be completable in ONE coding iteration (~10-30 minutes).
- If you can't describe the change in 2-3 sentences, split it.
- Order stories by dependency: schema/data → backend/logic → UI/frontend.
- Every story must have "Typecheck/lint passes" as a criterion.
- UI stories must add "Verify in browser" as a criterion.

## Acceptance Criteria Rules

- Must be VERIFIABLE, not vague.
- Good: "Filter dropdown has options: All, Active, Completed"
- Bad: "Works correctly"
- Good: "Clicking delete shows confirmation dialog"
- Bad: "Good UX"

## Output

Save the completed PRD to `tasks/prd-[feature-name].md` (kebab-case).
Do NOT save to harness/ — the harness directory is for engine files.
