#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/_common.sh"

RUN_LOG="autoresearch-results/logs/evaluate-run.log"
exec > >(tee -a "$RUN_LOG") 2>&1

for i in $(seq 1 "$MAX_ITERATIONS"); do
  TIMESTAMP=$(date +%Y%m%d-%H%M%S)
  echo "========================================"
  echo "[$(date)] Evaluate — Iteration $i / $MAX_ITERATIONS"
  echo "========================================"
  run_step "$SCRIPT_DIR/prompts/evaluate.md" "Evaluate" "$i" "evaluate-${TIMESTAMP}-${i}"

  # Stop if no prototypes are available to evaluate
  if [[ -f autoresearch-results/current_evaluation.md ]] && grep -q '^No prototypes available\.$' autoresearch-results/current_evaluation.md; then
    echo "[$(date)] No prototypes available to evaluate. Exiting."
    break
  fi
done
