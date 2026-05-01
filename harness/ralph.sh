#!/usr/bin/env bash
# ralph.sh — Autonomous agent loop with Goal-Driven persistence.
# Spawns fresh Claude Code instances until all prd.json stories pass
# AND success criteria are met.
#
# Usage:
#   cd harness
#   ./ralph.sh                              # default: 10 iterations, claude
#   ./ralph.sh --tool claude 5              # 5 iterations, claude
#   ./ralph.sh --persist --timeout 900      # persist mode, 15min timeout
#   ./ralph.sh --init --persist 20          # init check + persist + 20 iters
#
# Goal-Driven integration:
#   - Reads goal + successCriteria from prd.json
#   - Timeout per iteration (--timeout, default 600s) with auto-restart
#   - Inactivity detection: if agent stalls, kills and retries
#   - Persist mode (--persist): resets counter after MAX_ITERATIONS,
#     keeps running until criteria met — "DO NOT STOP UNTIL DONE"
#   - After COMPLETE signal: verifies successCriteria before exiting

set -e

# ═══════════════════════════════════════════════════════════════════════
# Configuration
# ═══════════════════════════════════════════════════════════════════════
TOOL="claude"              # default tool: claude
MAX_ITERATIONS=10
RUN_INIT=false             # whether to run init.sh before starting
ITERATION_TIMEOUT=600      # max seconds per iteration (10 min default)
PERSIST=false              # keep going after max iterations? (GD mode)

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
    --persist|-p)
      PERSIST=true
      shift
      ;;
    --timeout|-t)
      ITERATION_TIMEOUT="$2"
      shift 2
      ;;
    --timeout=*)
      ITERATION_TIMEOUT="${1#*=}"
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
# Watchdog: run agent with timeout + inactivity detection
# ═══════════════════════════════════════════════════════════════════════
run_agent_with_timeout() {
  local iteration="$1"
  local output_file="$SCRIPT_DIR/.ralph-output-$iteration"
  local agent_pid_file="$SCRIPT_DIR/.ralph-pid-$iteration"

  # ── Launch agent in background, capture output to temp file ──────
  if [[ "$TOOL" == "claude" ]]; then
    claude --dangerously-skip-permissions --print \
      < "$SCRIPT_DIR/CLAUDE.md" \
      > "$output_file" 2>&1 &
    echo $! > "$agent_pid_file"
  else
    cat "$SCRIPT_DIR/CLAUDE.md" | amp --dangerously-allow-all \
      > "$output_file" 2>&1 &
    echo $! > "$agent_pid_file"
  fi

  local agent_pid=$(cat "$agent_pid_file")

  # ── Monitor with timeout ──────────────────────────────────────────
  local elapsed=0
  local check_interval=15  # check every 15s (GD: "check activity every 5 min" → 15s is more practical for code)
  local last_size=0
  local stall_count=0
  local max_stalls=4        # 4 * 15s = 60s of no output = stalled

  while kill -0 "$agent_pid" 2>/dev/null; do
    sleep "$check_interval"
    elapsed=$((elapsed + check_interval))

    # ── Timeout check ───────────────────────────────────────────
    if [ "$elapsed" -ge "$ITERATION_TIMEOUT" ]; then
      echo ""
      echo "  ⏱ TIMEOUT: Iteration $iteration exceeded ${ITERATION_TIMEOUT}s"
      echo "  Killing subagent (PID $agent_pid) and restarting..."
      kill -9 "$agent_pid" 2>/dev/null || true
      wait "$agent_pid" 2>/dev/null || true
      echo "  $(date): Iteration $iteration timed out after ${elapsed}s" >> "$PROGRESS_FILE"
      rm -f "$agent_pid_file"
      return 1  # signal: timed out
    fi

    # ── Inactivity detection (GD: "if subagent is inactive...") ──
    if [ -f "$output_file" ]; then
      local current_size=$(wc -c < "$output_file" 2>/dev/null || echo 0)
      if [ "$current_size" -eq "$last_size" ]; then
        stall_count=$((stall_count + 1))
        if [ "$stall_count" -ge "$max_stalls" ]; then
          echo ""
          echo "  💤 INACTIVE: No output for $((stall_count * check_interval))s"
          echo "  Killing stalled subagent (PID $agent_pid) and restarting..."
          kill -9 "$agent_pid" 2>/dev/null || true
          wait "$agent_pid" 2>/dev/null || true
          echo "  $(date): Iteration $iteration killed — inactive for $((stall_count * check_interval))s" >> "$PROGRESS_FILE"
          rm -f "$agent_pid_file"
          return 2  # signal: inactive
        fi
      else
        stall_count=0  # reset stall counter on any output
      fi
      last_size=$current_size
    fi
  done

  wait "$agent_pid" 2>/dev/null || true
  local exit_code=$?
  rm -f "$agent_pid_file"

  # ── Read captured output ────────────────────────────────────────
  cat "$output_file" 2>/dev/null
  rm -f "$output_file"

  return $exit_code
}

# ═══════════════════════════════════════════════════════════════════════
# Display Goal (GD: the master agent's north star)
# ═══════════════════════════════════════════════════════════════════════
echo "=============================================================="
echo "  Ralph — Goal-Driven Agent Loop"
echo "  Tool: $TOOL | Max iterations: $MAX_ITERATIONS"
echo "  Timeout: ${ITERATION_TIMEOUT}s/iter | Persist: $PERSIST"
echo "=============================================================="

if [ -f "$PRD_FILE" ]; then
  GOAL=$(jq -r '.goal // "No goal defined"' "$PRD_FILE" 2>/dev/null || echo "Unknown")
  echo ""
  echo "  GOAL: $GOAL"
  echo ""

  # Show success criteria
  CRITERIA_COUNT=$(jq '[.successCriteria[]] | length' "$PRD_FILE" 2>/dev/null || echo 0)
  if [ "$CRITERIA_COUNT" -gt 0 ]; then
    echo "  Success Criteria ($CRITERIA_COUNT):"
    jq -r '.successCriteria[] | "    ✓ [ ] \(.)"' "$PRD_FILE" 2>/dev/null || true
    echo ""
  fi
fi
echo "=============================================================="

# ═══════════════════════════════════════════════════════════════════════
# Main loop (with persist wrapper)
# ═══════════════════════════════════════════════════════════════════════
ITERATION=0
TOTAL_ITERATIONS=0

while true; do
  ITERATION=$((ITERATION + 1))
  TOTAL_ITERATIONS=$((TOTAL_ITERATIONS + 1))

  echo ""
  echo "==============================================================="
  echo "  Iteration $ITERATION (total: $TOTAL_ITERATIONS)  ($TOOL)"
  echo "==============================================================="

  # Show current story status before this iteration
  if [ -f "$PRD_FILE" ]; then
    PENDING=$(jq '[.userStories[] | select(.passes == false)] | length' "$PRD_FILE" 2>/dev/null || echo "?")
    DONE=$(jq '[.userStories[] | select(.passes == true)] | length' "$PRD_FILE" 2>/dev/null || echo "?")
    echo "  Stories: $DONE done, $PENDING remaining"
  fi

  # ── Run the coding agent with watchdog ────────────────────────────
  OUTPUT=$(run_agent_with_timeout "$ITERATION" 2>&1 | tee /dev/stderr) || true
  AGENT_EXIT_CODE=$?

  # Handle timeout/inactivity
  if [ "$AGENT_EXIT_CODE" -eq 1 ]; then
    echo "  Retrying with fresh subagent..."
    sleep 2
    # Don't count timeout against iteration limit for persist mode
    continue
  elif [ "$AGENT_EXIT_CODE" -eq 2 ]; then
    echo "  Retrying with fresh subagent..."
    sleep 2
    continue
  fi

  # ── Check for completion signal ───────────────────────────────────
  if echo "$OUTPUT" | grep -q "<promise>COMPLETE</promise>"; then
    echo ""
    echo "=============================================================="
    echo "  SUBAGENT DECLARES COMPLETE"
    echo "  At iteration $ITERATION (total: $TOTAL_ITERATIONS)"
    echo "=============================================================="

    # ── GD: Master agent verifies successCriteria before accepting ──
    echo ""
    echo "Master agent: verifying success criteria..."

    ALL_CRITERIA_MET=true

    # Criterion: all stories pass
    PENDING=$(jq '[.userStories[] | select(.passes == false)] | length' "$PRD_FILE" 2>/dev/null || echo "?")
    if [ "$PENDING" != "0" ]; then
      echo "  ✗ NOT MET: $PENDING stories still pending"
      ALL_CRITERIA_MET=false
    else
      echo "  ✓ MET: All userStories marked passing"
    fi

    # Criterion: prd.json valid
    if jq empty "$PRD_FILE" 2>/dev/null; then
      echo "  ✓ MET: prd.json is valid JSON"
    else
      echo "  ✗ NOT MET: prd.json is corrupted"
      ALL_CRITERIA_MET=false
    fi

    # Criterion: repo clean (no dirty git state from incomplete work)
    if [ -n "$(git status --porcelain 2>/dev/null || true)" ]; then
      echo "  ⚠ WARNING: uncommitted changes — agent may have left work in progress"
    else
      echo "  ✓ MET: working tree clean"
    fi

    if [ "$ALL_CRITERIA_MET" = true ]; then
      echo ""
      echo "  ALL SUCCESS CRITERIA MET. Goal achieved."
      echo ""
      echo "  Post-completion harness verification:"
      echo "    → Review harness/clean-state-checklist.md"
      echo "    → Score with harness/evaluator-rubric.md"
      echo "    → Run: bash harness/init.sh"
      echo ""
      echo "  Sync passes status back to feature_list.json:"
      echo "    → Update status to 'passing', add evidence from progress.md"

      # Clean up temp files
      rm -f "$SCRIPT_DIR"/.ralph-output-* "$SCRIPT_DIR"/.ralph-pid-*
      exit 0
    else
      echo ""
      echo "  CRITERIA NOT MET. Subagent claimed done but verification failed."
      echo "  Restarting subagent to continue work... (GD: 'ask subagent to continue')"
      sleep 2
      continue
    fi
  fi

  echo ""
  echo "  Iteration $ITERATION complete. Continuing..."

  # ── Quick harness check between iterations ─────────────────────────
  if ! jq empty "$PRD_FILE" 2>/dev/null; then
    echo "  WARNING: prd.json is no longer valid JSON! Check the file."
  fi

  # ── Persist mode: reset counter when max reached ───────────────────
  if [ "$ITERATION" -ge "$MAX_ITERATIONS" ]; then
    if [ "$PERSIST" = true ]; then
      echo ""
      echo "=============================================================="
      echo "  Persist mode: $ITERATION/$MAX_ITERATIONS iterations done."
      echo "  Resetting counter — continuing until criteria met."
      echo "  (GD: 'DO NOT STOP UNTIL SUCCESS CRITERIA ARE MET')"
      echo "  Total iterations so far: $TOTAL_ITERATIONS"
      echo "=============================================================="
      ITERATION=0
      sleep 5
      continue
    else
      echo ""
      echo "=============================================================="
      echo "  Ralph reached max iterations ($MAX_ITERATIONS) without"
      echo "  completing all stories."
      echo ""
      echo "  Tip: re-run with --persist to keep going automatically."
      echo ""
      echo "  Check progress: cat harness/progress.md"
      echo "  Check PRD state: jq '.userStories[] | {id,passes}' harness/prd.json"
      echo "=============================================================="

      # Clean up temp files
      rm -f "$SCRIPT_DIR"/.ralph-output-* "$SCRIPT_DIR"/.ralph-pid-*
      exit 1
    fi
  fi

  sleep 2
done
