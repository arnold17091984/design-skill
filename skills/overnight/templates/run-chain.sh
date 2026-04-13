#!/bin/bash
# Overnight Skill — Chain Execution Script
# Splits the overnight run into batches to avoid context window exhaustion.
# Each batch runs in an independent Claude CLI session with fresh context.
#
# Usage: nohup bash ~/.claude/skills/overnight/templates/run-chain.sh /path/to/project 360 &

set -euo pipefail

PROJECT_DIR="${1:-.}"
TOTAL_MINUTES="${2:-360}"
STATE_DIR="$PROJECT_DIR/.overnight-state"

# Ensure state directory exists
mkdir -p "$STATE_DIR/logs"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Overnight chain started — $TOTAL_MINUTES minutes budget" | tee -a "$STATE_DIR/logs/chain.log"

# Batch definitions: [phases] [time_percent]
BATCHES=(
  "0,1a,1b,1c:15"    # Batch 1: Setup + Infrastructure (15%)
  "2,3:28"            # Batch 2: Code QA + Interactive QA (28%)
  "4,5,6,7:23"        # Batch 3: Design + Performance + Deps + Docs (23%)
  "8,9,10:34"         # Batch 4: Fix + Regression + Report (34%)
)

for i in "${!BATCHES[@]}"; do
  IFS=':' read -r PHASES TIME_PCT <<< "${BATCHES[$i]}"
  BATCH_NUM=$((i + 1))
  BATCH_MINUTES=$(( TOTAL_MINUTES * TIME_PCT / 100 ))
  LOG_FILE="$STATE_DIR/logs/batch-${BATCH_NUM}.log"

  echo "[$(date '+%Y-%m-%d %H:%M:%S')] Starting batch $BATCH_NUM (phases: $PHASES, ${BATCH_MINUTES}m)" | tee -a "$STATE_DIR/logs/chain.log"

  # Build the prompt for this batch
  PROMPT="$(cat <<PROMPT_EOF
You are running batch $BATCH_NUM of the overnight skill chain execution.

Read .overnight-state/meta.json to understand current state.
Execute phases: $PHASES
Time budget: $BATCH_MINUTES minutes

CRITICAL RULES:
1. Read previous phase output.json files before starting
2. Write your phase output.json files when done
3. Save all issues to .overnight-state/issues/all-issues.json
4. Update meta.json phase statuses as you complete each phase
5. If a phase is already "completed" in meta.json, skip it
6. All analysis work must be delegated to subagents to preserve context
PROMPT_EOF
)"

  # Execute batch
  cd "$PROJECT_DIR"
  claude -p "$PROMPT" --allowedTools '*' 2>&1 | tee "$LOG_FILE"
  EXIT_CODE=${PIPESTATUS[0]}

  if [ $EXIT_CODE -ne 0 ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Batch $BATCH_NUM failed (exit $EXIT_CODE), retrying once..." | tee -a "$STATE_DIR/logs/chain.log"
    claude -p "$PROMPT

Previous execution failed. Read .overnight-state/meta.json and resume from where it left off." \
      --allowedTools '*' 2>&1 | tee -a "$LOG_FILE"
  fi

  echo "[$(date '+%Y-%m-%d %H:%M:%S')] Batch $BATCH_NUM completed" | tee -a "$STATE_DIR/logs/chain.log"
done

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Overnight chain completed" | tee -a "$STATE_DIR/logs/chain.log"

# macOS notification
if command -v osascript &>/dev/null; then
  osascript -e 'display notification "Overnight chain execution completed. Check morning-report.md" with title "Overnight Complete" sound name "Glass"'
fi
