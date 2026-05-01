#!/usr/bin/env bash
# new-feature.sh — Bootstrap a new feature into the harness system.
#
# Usage:
#   bash harness/scripts/new-feature.sh task-priority
#   bash harness/scripts/new-feature.sh "pig-env-control"
#
# This script:
#   1. Creates a PRD template in tasks/
#   2. Creates a skeleton prd.json in harness/
#   3. Archives the previous prd.json if one exists
#   4. Prints next steps

set -euo pipefail

FEATURE_NAME="${1:-}"
if [ -z "$FEATURE_NAME" ]; then
  echo "Usage: bash harness/scripts/new-feature.sh <feature-name>"
  echo "Example: bash harness/scripts/new-feature.sh task-priority"
  exit 1
fi

# Convert to kebab-case (basic: lowercase, spaces→hyphens)
FEATURE_NAME=$(echo "$FEATURE_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS_DIR="$(dirname "$SCRIPT_DIR")"
PROJECT_ROOT="$(dirname "$HARNESS_DIR")"
PRD_FILE="$HARNESS_DIR/prd.json"
PROGRESS_FILE="$HARNESS_DIR/progress.md"
ARCHIVE_DIR="$HARNESS_DIR/archive"
TASKS_DIR="$PROJECT_ROOT/tasks"

echo "============================================================"
echo "  New Feature Bootstrap"
echo "  Feature: $FEATURE_NAME"
echo "============================================================"
echo ""

# ── Create tasks/ directory if needed ──────────────────────────
mkdir -p "$TASKS_DIR"

# ── Step 1: Create PRD template in tasks/ ──────────────────────
PRD_TEMPLATE="$HARNESS_DIR/templates/PRD-TEMPLATE.md"
PRD_OUTPUT="$TASKS_DIR/prd-$FEATURE_NAME.md"

if [ -f "$PRD_TEMPLATE" ]; then
  if [ -f "$PRD_OUTPUT" ]; then
    echo "[!] Warning: $PRD_OUTPUT already exists."
    echo "    To overwrite, delete it first: rm $PRD_OUTPUT"
  else
    cp "$PRD_TEMPLATE" "$PRD_OUTPUT"
    echo "[1/4] Created PRD template: $PRD_OUTPUT"
  fi
else
  echo "[!] PRD template not found at $PRD_TEMPLATE"
  exit 1
fi

# ── Step 2: Archive previous prd.json if it exists ─────────────
if [ -f "$PRD_FILE" ]; then
  PREV_BRANCH=$(jq -r '.branchName // "unknown"' "$PRD_FILE" 2>/dev/null || echo "unknown")
  PREV_FOLDER=$(echo "$PREV_BRANCH" | sed 's|^ralph/||')

  if [ "$PREV_BRANCH" != "unknown" ]; then
    DATE=$(date +%Y-%m-%d)
    ARCHIVE_FOLDER="$ARCHIVE_DIR/$DATE-$PREV_FOLDER"
    mkdir -p "$ARCHIVE_FOLDER"
    cp "$PRD_FILE" "$ARCHIVE_FOLDER/"
    [ -f "$PROGRESS_FILE" ] && cp "$PROGRESS_FILE" "$ARCHIVE_FOLDER/"
    echo "[2/4] Archived previous run: $PREV_BRANCH → $ARCHIVE_FOLDER"
  fi
fi

# ── Step 3: Generate skeleton prd.json ─────────────────────────
cat > "$PRD_FILE" << PRDEOF
{
  "project": "[YOUR-PROJECT-NAME]",
  "branchName": "ralph/$FEATURE_NAME",
  "goal": "[GOAL: The single overarching objective this sprint must achieve.]",
  "successCriteria": [
    "[CRITERION 1: Objective, verifiable condition]",
    "All userStories pass their acceptance criteria",
    "bash harness/init.sh exits 0",
    "harness/clean-state-checklist.md all checks pass",
    "harness/evaluator-rubric.md scores ≥ 10/12"
  ],
  "description": "[Feature description — what this sprint delivers]",
  "source": "Derived from harness/feature_list.json. Master source of truth is feature_list.json.",
  "userStories": [
    {
      "id": "US-001",
      "title": "[Story Title]",
      "description": "As a [user], I want [feature] so that [benefit].",
      "acceptanceCriteria": [
        "[Specific, verifiable criterion]",
        "Typecheck passes",
        "Tests pass"
      ],
      "priority": 1,
      "passes": false,
      "notes": ""
    }
  ]
}
PRDEOF
echo "[3/4] Generated skeleton: $PRD_FILE"

# ── Step 4: Reset progress.md ──────────────────────────────────
cat > "$PROGRESS_FILE" << PROGEOF
# Progress Log

## Codebase Patterns

_No patterns recorded yet. Patterns will be added as iterations discover them._

## Current Verified State

- **Repository root**: $(basename "$PROJECT_ROOT")
- **Feature branch**: ralph/$FEATURE_NAME
- **Standard startup**: bash harness/init.sh
- **Current active feature**: _none_
- **Current blocker**: _none_
- **Started**: $(date)

---

## Iteration Log

_(No iterations yet. Iteration entries will be appended as Ralph runs.)_
PROGEOF
echo "[4/4] Reset progress log: $PROGRESS_FILE"

# ── Summary ─────────────────────────────────────────────────────
echo ""
echo "============================================================"
echo "  BOOTSTRAP COMPLETE"
echo "============================================================"
echo ""
echo "  Next steps:"
echo ""
echo "  1. Fill in the PRD template:"
echo "     \$EDITOR $PRD_OUTPUT"
echo ""
echo "     Or let Claude help:"
echo "     cat harness/prompts/generate-prd.md"
echo "     (paste the content into Claude Code)"
echo ""
echo "  2. After PRD is complete, convert to prd.json:"
echo "     cat harness/prompts/convert-to-prd-json.md"
echo "     (paste the content into Claude Code)"
echo ""
echo "     Or manually edit:"
echo "     \$EDITOR $PRD_FILE"
echo ""
echo "  3. Fill in Goal and Success Criteria in $PRD_FILE"
echo ""
echo "  4. Optionally sync to feature_list.json"
echo ""
echo "  5. Run Ralph:"
echo "     cd harness && ./ralph.sh --init --persist"
echo ""
echo "  Files created/modified:"
echo "    $PRD_OUTPUT"
echo "    $PRD_FILE"
echo "    $PROGRESS_FILE"
