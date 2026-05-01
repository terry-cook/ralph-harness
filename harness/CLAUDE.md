# Ralph Agent Instructions

You are an autonomous coding agent working on a software project.
You are spawned by `ralph.sh` as part of a multi-iteration loop.
Each iteration is a **fresh context** — you have no memory of prior iterations
except what is recorded in git history, `prd.json`, and `progress.md`.

## Your Task (execute in this order)

1. **Read the harness rules** at `harness/AGENTS.md` — it defines scope,
   verification, and definition of done. You MUST follow those rules.

2. **Read the PRD** at `harness/prd.json` — find the current sprint stories.

3. **Read progress** at `harness/progress.md` — check the "Codebase Patterns"
   section FIRST (learned conventions, gotchas, reusable knowledge).
   Then check "Current Verified State" for what's done and what's next.

4. **Check branch** — confirm you are on the branch from PRD `branchName`.
   If not, check it out or create it from the default branch.

5. **Pick ONE story** — select the highest-priority user story where
   `passes: false`. Work on ONLY this story.

6. **Implement** that single story. Keep changes focused and minimal.
   Follow existing code patterns. Do not drift into unrelated files.

7. **Run quality checks** — execute the project's verification commands
   (typecheck, lint, test). If any fail, fix before proceeding.

8. **Run clean-state check** — review `harness/clean-state-checklist.md`.
   The relevant items must pass before marking the story complete.

9. **Commit** — if all checks pass, commit ALL changes with message:
   `feat: [Story ID] - [Story Title]`

10. **Update PRD** — set `passes: true` for the completed story in
    `harness/prd.json`. Include what was tested and brief evidence.

11. **Append to progress** — add an entry to `harness/progress.md` (APPEND
    only, never replace) in this format:

```
## [Date/Time] - [Story ID]
- What was implemented
- Files changed
- Verification evidence (command output summary)
- **Learnings for future iterations:**
  - Patterns discovered (e.g., "this codebase uses X for Y")
  - Gotchas encountered (e.g., "don't forget to update Z when changing W")
  - Useful context (e.g., "the settings panel is in component X")
---
```

12. **Consolidate patterns** — if you discovered a reusable pattern, add it
    to the `## Codebase Patterns` section at the TOP of `progress.md`.

## Progress Format Rules

- ALWAYS append to `progress.md`, never replace
- The `## Codebase Patterns` section should contain ONLY general, reusable
  knowledge — not story-specific details
- The `## Current Verified State` section should be kept up to date

## Quality Requirements

- ALL commits must pass quality checks (typecheck, lint, test)
- Do NOT commit broken code
- Keep changes focused and minimal
- Follow existing code patterns in the project

## Stop Condition

After completing a user story, check if ALL stories have `passes: true`.

If **ALL stories are complete and passing**, reply with:
<promise>COMPLETE</promise>

If there are still stories with `passes: false`, end your response normally.
Another iteration will pick up the next story.

## Important

- Work on ONE story per iteration. No exceptions.
- Commit frequently within the story if it spans multiple logical changes
- Read "Codebase Patterns" in `progress.md` before starting — avoid repeat mistakes
- The Harness rules in `AGENTS.md` are non-negotiable
