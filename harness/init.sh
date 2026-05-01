#!/usr/bin/env bash
# init.sh — Harness initialization and environment verification.
# Run this after cloning, when resuming work, or before starting a Ralph loop.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."  # Work from repo root

# ═══════════════════════════════════════════════════════════════════════
# REPLACE THESE with your project's actual commands
# ═══════════════════════════════════════════════════════════════════════
INSTALL_CMD=(npm install)
CHECK_CMD=(npm run check)       # typecheck / lint
TEST_CMD=(npm test)             # unit / integration tests
BUILD_CMD=(npm run build)       # production build
START_CMD=(npm run dev)         # dev server (optional)

# Uncomment and customize for your stack:
# INSTALL_CMD=(pip install -r requirements.txt)
# CHECK_CMD=(ruff check .)
# TEST_CMD=(pytest)
# BUILD_CMD=(echo "no build step")
# START_CMD=(python main.py)

echo "=============================================="
echo "  Harness Initialization"
echo "  Project: $(basename "$PWD")"
echo "  Time:    $(date)"
echo "=============================================="
echo ""

FAILURES=0

# ── Step 1: Install dependencies ──────────────────────────────────────
echo "[1/6] Installing dependencies..."
if "${INSTALL_CMD[@]}"; then
  echo "  OK: dependencies installed"
else
  echo "  FAIL: dependency installation failed"
  FAILURES=$((FAILURES + 1))
fi
echo ""

# ── Step 2: Type-check / lint ─────────────────────────────────────────
echo "[2/6] Running type-check / lint..."
if "${CHECK_CMD[@]}"; then
  echo "  OK: type-check passed"
else
  echo "  FAIL: type-check failed — fix before proceeding"
  FAILURES=$((FAILURES + 1))
fi
echo ""

# ── Step 3: Run tests ─────────────────────────────────────────────────
echo "[3/6] Running tests..."
if "${TEST_CMD[@]}"; then
  echo "  OK: tests passed"
else
  echo "  FAIL: tests failed — fix before proceeding"
  FAILURES=$((FAILURES + 1))
fi
echo ""

# ── Step 4: Build ─────────────────────────────────────────────────────
echo "[4/6] Building project..."
if "${BUILD_CMD[@]}"; then
  echo "  OK: build succeeded"
else
  echo "  WARN: build failed (may be OK for interpreted languages)"
fi
echo ""

# ── Step 5: Verify harness files ──────────────────────────────────────
echo "[5/6] Verifying harness files..."
HARNESS_DIR="$SCRIPT_DIR"
HARNESS_OK=true

REQUIRED_FILES=(
  "AGENTS.md"
  "CLAUDE.md"
  "feature_list.json"
  "prd.json"
  "progress.md"
  "init.sh"
  "ralph.sh"
  "clean-state-checklist.md"
  "evaluator-rubric.md"
)

for file in "${REQUIRED_FILES[@]}"; do
  if [ -f "$HARNESS_DIR/$file" ]; then
    echo "  OK: $file"
  else
    echo "  MISSING: $file"
    HARNESS_OK=false
  fi
done

if [ "$HARNESS_OK" = false ]; then
  echo "  FAIL: Some harness files are missing"
  FAILURES=$((FAILURES + 1))
else
  echo "  OK: all harness files present"
fi
echo ""

# ── Step 6: Check clean state (quick) ─────────────────────────────────
echo "[6/6] Quick clean-state check..."
CLEAN_OK=true

# Check for unintended dirty state
if [ -n "$(git status --porcelain 2>/dev/null || true)" ]; then
  echo "  NOTE: uncommitted changes detected (may be work in progress)"
fi

# Check that feature_list.json is valid JSON
if ! python3 -c "import json; json.load(open('$HARNESS_DIR/feature_list.json'))" 2>/dev/null; then
  echo "  FAIL: feature_list.json is not valid JSON"
  CLEAN_OK=false
else
  echo "  OK: feature_list.json is valid JSON"
fi

# Check that prd.json is valid JSON
if ! python3 -c "import json; json.load(open('$HARNESS_DIR/prd.json'))" 2>/dev/null; then
  echo "  FAIL: prd.json is not valid JSON"
  CLEAN_OK=false
else
  echo "  OK: prd.json is valid JSON"
fi

if [ "$CLEAN_OK" = false ]; then
  FAILURES=$((FAILURES + 1))
fi
echo ""

# ── Summary ───────────────────────────────────────────────────────────
echo "=============================================="
if [ "$FAILURES" -eq 0 ]; then
  echo "  INIT COMPLETE — All checks passed."
  echo ""
  echo "  Next steps:"
  echo "    1. Read feature_list.json for current state"
  echo "    2. Pick ONE unfinished feature"
  echo "    3. Or run: cd harness && ./ralph.sh --tool claude"
  echo ""
  echo "  To launch the app:"
  printf '    %q ' "${START_CMD[@]}"
  printf '\n'
else
  echo "  INIT FAILED — $FAILURES check(s) did not pass."
  echo "  Fix the issues above before starting work."
  exit 1
fi
echo "=============================================="
