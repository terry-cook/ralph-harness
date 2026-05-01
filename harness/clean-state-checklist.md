# Clean State Checklist

Run this checklist **before marking any feature as done** and
**at the end of every session**.

## Build & Verification

- [ ] Standard startup path works: `bash harness/init.sh`
- [ ] Type-check / lint passes with no errors or warnings
- [ ] All tests pass
- [ ] Build completes successfully (if applicable)

## Scope Discipline

- [ ] Only the intended feature was changed — no unrelated files modified
- [ ] If scope had to expand, the reason is documented in `progress.md`
- [ ] Feature boundary matches `feature_list.json` description

## Artifact Integrity

- [ ] `feature_list.json` is valid JSON and reflects actual feature status
- [ ] `prd.json` is valid JSON (if in Ralph mode)
- [ ] `progress.md` has been updated with current state
- [ ] All evidence fields are populated (not empty)

## Repository Hygiene

- [ ] No unintended files in `git status`
- [ ] No sensitive data staged (.env, credentials, secrets)
- [ ] No build artifacts or `node_modules/` committed
- [ ] No half-finished work left undocumented

## Restartability

- [ ] `bash harness/init.sh` runs cleanly from a fresh clone context
- [ ] The next session can understand current state from `progress.md` alone
- [ ] No manual repair steps required before resuming work

## Ralph-Specific (if running in loop mode)

- [ ] `prd.json` story status matches actual git state
- [ ] `progress.md` "Codebase Patterns" section is up to date
- [ ] Archive folder has previous runs (if branch was changed)
- [ ] `.last-branch` file exists and contains correct branch name

## Sign-off

- [ ] All above checks passed
- [ ] Ready to mark feature as `passing` / `passes: true`
