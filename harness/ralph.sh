#!/usr/bin/env bash
# ralph.sh — Autonomous agent loop.
# Spawns fresh Claude Code instances until all prd.json stories pass.
#
# Usage:
#   cd harness
#   ./ralph.sh                        # default: 10 iterations, claude
#   ./ralph.sh --tool claude 5        # 5 iterations, claude
#   ./ralph.sh 20                     # 20 iterations, claude (default tool)
#
# Harness integration:
#   - Before first iteration: optionally runs init.sh (if --init flag)
#   - After each iteration: checks if story was marked passing
#   - Archives previous branch runs automatically

set -e

# ═══════════════════════════════════════════════════════════════════════
# Configuration
# ═══════════════════════════════════════════════════════════════════════
TOOL="claude"         # default tool: claude
MAX_ITERATIONS=10
RUN_INIT=false        # whether to run init.sh before starting

# ═══════════════════════════════════════════════════════════════════════
# Parse arguments
# ═══════════════════════════════════════════════════════════════════════
while [[ $# -gt 0 ]]; do
  case $1 in
    --tool)
      TOOL="$2"
      shift 2
      ;;
    --tool=*)
      TOOL="${1#*=}"
      shift
      ;;
    --init|-i)
      RUN_INIT=true
      shift
      ;;
    *)
      if [[ "$1" =~ ^[0-9]+$ ]]; then
        MAX_ITERATIONS="$1"
      fi
      shift
      ;;
  esac
done

# ═══════════════════════════════════════════════════════════════════════
# Validate
# ═══════════════════════════════════════════════════════════════════════
if [[ "$TOOL" != "claude" && "$TOOL" != "amp" ]]; then
  echo "Error: Invalid tool '$TOOL'. Must be 'claude' or 'amp'."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRD_FILE="$SCRIPT_DIR/prd.json"
PROGRESS_FILE="$SCRIPT_DIR/progress.md"
ARCHIVE_DIR="$SCRIPT_DIR/archive"
LAST_BRANCH_FILE="$SCRIPT_DIR/.last-branch"

# ═══════════════════════════════════════════════════════════════════════
# Archive previous run if branch changed
# ═══════════════════════════════════════════════════════════════════════
if [ -f "$PRD_FILE" ] && [ -f "$LAST_BRANCH_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  LAST_BRANCH=$(cat "$LAST_BRANCH_FILE" 2>/dev/null || echo "")

  if [ -n "$CURRENT_BRANCH" ] && [ -n "$LAST_BRANCH" ] && [ "$CURRENT_BRANCH" != "$LAST_BRANCH" ]; then
    DATE=$(date +%Y-%m-%d)
    FOLDER_NAME=$(echo "$LAST_BRANCH" | sed 's|^ralph/||')
    ARCHIVE_FOLDER="$ARCHIVE_DIR/$DATE-$FOLDER_NAME"

    echo "Archiving previous run: $LAST_BRANCH"
    mkdir -p "$ARCHIVE_FOLDER"
    [ -f "$PRD_FILE" ] && cp "$PRD_FILE" "$ARCHIVE_FOLDER/"
    [ -f "$PROGRESS_FILE" ] && cp "$PROGRESS_FILE" "$ARCHIVE_FOLDER/"
    echo "  Archived to: $ARCHIVE_FOLDER"

    # Reset progress for new feature
    echo "# Progress Log" > "$PROGRESS_FILE"
    echo "" >> "$PROGRESS_FILE"
    echo "## Codebase Patterns" >> "$PROGRESS_FILE"
    echo "" >> "$PROGRESS_FILE"
    echo "## Current Verified State" >> "$PROGRESS_FILE"
    echo "- Started: $(date)" >> "$PROGRESS_FILE"
  fi
fi

# Track current branch
if [ -f "$PRD_FILE" ]; then
  CURRENT_BRANCH=$(jq -r '.branchName // empty' "$PRD_FILE" 2>/dev/null || echo "")
  if [ -n "$CURRENT_BRANCH" ]; then
    echo "$CURRENT_BRANCH" > "$LAST_BRANCH_FILE"
  fi
fi

# ═══════════════════════════════════════════════════════════════════════
# Initialize progress file if missing
# ═══════════════════════════════════════════════════════════════════════
if [ ! -f "$PROGRESS_FILE" ]; then
  echo "# Progress Log" > "$PROGRESS_FILE"
  echo "" >> "$PROGRESS_FILE"
  echo "## Codebase Patterns" >> "$PROGRESS_FILE"
  echo "" >> "$PROGRESS_FILE"
  echo "## Current Verified State" >> "$PROGRESS_FILE"
  echo "- Started: $(date)" >> "$PROGRESS_FILE"
fi

# ═══════════════════════════════════════════════════════════════════════
# Pre-flight: optional init.sh
# ═══════════════════════════════════════════════════════════════════════
if [ "$RUN_INIT" = true ]; then
  echo "Running pre-flight init.sh..."
  bash "$SCRIPT_DIR/init.sh" || {
    echo "ERROR: init.sh failed. Fix issues before running Ralph."
    exit 1
  }
  echo ""
fi

# ═══════════════════════════════════════════════════════════════════════
# Main loop
# ═══════════════════════════════════════════════════════════════════════
echo "=============================================================="
echo "  Ralph — Autonomous Agent Loop"
echo "  Tool: $TOOL | Max iterations: $MAX_ITERATIONS"
echo "  PRD:  $PRD_FILE"
echo "=============================================================="

for i in $(seq 1 $MAX_ITERATIONS); do
  echo ""
  echo "==============================================================="
  echo "  Iteration $i of $MAX_ITERATIONS  ($TOOL)"
  echo "==============================================================="

  # Show current story status before this iteration
  if [ -f "$PRD_FILE" ]; then
    PENDING=$(jq '[.userStories[] | select(.passes == false)] | length' "$PRD_FILE" 2>/dev/null || echo "?")
    DONE=$(jq '[.userStories[] | select(.passes == true)] | length' "$PRD_FILE" 2>/dev/null || echo "?")
    echo "  Stories: $DONE done, $PENDING remaining"
  fi

  # ── Run the coding agent ──────────────────────────────────────────
  if [[ "$TOOL" == "claude" ]]; then
    OUTPUT=$(claude --dangerously-skip-permissions --print < "$SCRIPT_DIR/CLAUDE.md" 2>&1 | tee /dev/stderr) || true
  else
    # Amp path (if available)
    OUTPUT=$(cat "$SCRIPT_DIR/CLAUDE.md" | amp --dangerously-allow-all 2>&1 | tee /dev/stderr) || true
  fi

  # ── Check for completion signal ───────────────────────────────────
  if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
    echo ""
    echo "=============================================================="
    echo "  ALL STORIES COMPLETE!"
    echo "  Completed at iteration $i of $MAX_ITERATIONS"
    echo "=============================================================="

    # ── Post-completion harness verification ────────────────────────
    echo ""
    echo "Running post-completion harness verification..."
    echo "  → Review harness/clean-state-checklist.md"
    echo "  → Review harness/evaluator-rubric.md"
    echo "  → Run: bash harness/init.sh"
    echo ""
    echo "After verification, sync passes status back to feature_list.json:"
    echo "  → Manually update feature_list.json status to 'passing'"
    echo "  → Add evidence from progress.md"

    exit 0
  fi

  echo ""
  echo "  Iteration $i complete. Continuing..."

  # ── Quick harness check between iterations ─────────────────────────
  # Validate prd.json is still valid JSON (agent might have corrupted it)
  if ! jq empty "$PRD_FILE" 2>/dev/null; then
    echo "  WARNING: prd.json is no longer valid JSON! Check the file."
  fi

  sleep 2
done

echo ""
echo "=============================================================="
echo "  Ralph reached max iterations ($MAX_ITERATIONS) without"
echo "  completing all stories."
echo ""
echo "  Check progress: cat harness/progress.md"
echo "  Check PRD state: jq '.userStories[] | {id,passes}' harness/prd.json"
echo "=============================================================="
exit 1
