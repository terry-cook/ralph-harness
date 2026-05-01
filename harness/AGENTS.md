# AGENTS.md

[Project Name] — [One-sentence project purpose]

> This is the **Harness Constitution**. It defines the rules, boundaries, and
> expectations for every AI coding agent that works in this repository.
> Read it before writing any code.

## Startup Workflow

Before writing code, every agent session must:

1. **Confirm working directory** — `pwd` at repo root
2. **Read this file completely** — it defines the boundaries
3. **Read `progress.md`** — check "Current Verified State" and "Codebase Patterns"
4. **Read `feature_list.json`** — identify the highest-priority unfinished feature
5. **Run `bash harness/init.sh`** — verify environment is healthy
6. **Review recent commits** — `git log --oneline -10`

If baseline verification is failing: **fix that first.** Do not stack new
feature work on top of a broken starting state.

## Working Rules

- **One feature at a time.** Pick exactly one unfinished feature. Do not drift.
- **Verification required.** Do not claim done without running the verification
  commands and capturing evidence.
- **Stay in scope.** Do not modify files unrelated to the current feature unless
  a blocker forces a narrow supporting fix. If scope must expand, document why
  in `progress.md`.
- **Update artifacts before ending.** Update `progress.md` and
  `feature_list.json` (or `prd.json` if in a Ralph loop).
- **Leave clean state.** The next session must be able to run
  `bash harness/init.sh` immediately without manual repair.
- **Do not silently change verification rules.** If a test or check is wrong,
  fix it explicitly and document it.

## Required Artifacts

These files are the system of record. Chat history is not durable memory —
the repo files are.

| File | Purpose |
|------|---------|
| `harness/feature_list.json` | Feature registry — status, verification steps, evidence |
| `harness/prd.json` | Current sprint slice — Ralph loop reads this |
| `harness/progress.md` | Session log + Codebase Patterns (append-only) |
| `harness/init.sh` | Standard startup and verification path |
| `harness/clean-state-checklist.md` | Must pass before marking any feature done |
| `harness/evaluator-rubric.md` | Quality scoring matrix for completed features |

## Definition of Done

A feature is **done** only when ALL of the following are true:

- [ ] Target behavior is implemented and matches the feature description
- [ ] Required verification actually ran (typecheck, lint, tests) and passed
- [ ] `clean-state-checklist.md` checks all pass
- [ ] Evidence is recorded in `feature_list.json` (status + testedAt + evidence)
- [ ] `progress.md` is updated with what was done and learnings
- [ ] The repository remains restartable via `bash harness/init.sh`

## End of Session

Before ending a session (human or agent):

1. Update `harness/progress.md` with current state and learnings
2. Update `harness/feature_list.json` with new feature statuses
3. Record any unresolved risks or blockers
4. Commit with a descriptive message once work is in a safe state
5. Leave the repo clean — next session runs `bash harness/init.sh` immediately

## When Running in Ralph Loop Mode

When spawned by `ralph.sh`, each iteration is a **fresh context**. The agent:

- Reads `CLAUDE.md` for the per-iteration task list
- Picks ONE story from `prd.json` where `passes: false`
- Implements → verifies → commits → updates `prd.json` → appends `progress.md`
- Respects all Harness rules above (scope, verification, clean state)
- Reports `<promise>COMPLETE</promise>` only when ALL stories pass

## Escalation

If you encounter:
- **Unclear requirements** — check `feature_list.json` verification steps; if
  still unclear, flag in `progress.md` and stop
- **Architecture decisions** — consult project docs or escalate to user
- **Repeated verification failures** — update progress, flag as blocker, stop
- **Scope creep** — re-read the current feature's description; document any
  necessary scope expansion before proceeding
