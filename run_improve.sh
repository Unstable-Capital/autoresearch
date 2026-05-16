#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/_common.sh"

RUN_LOG="autoresearch-results/logs/improve-run.log"
exec > >(tee -a "$RUN_LOG") 2>&1

for i in $(seq 1 "$MAX_ITERATIONS"); do
  TIMESTAMP=$(date +%Y%m%d-%H%M%S)
  echo "========================================"
  echo "[$(date)] Improve — Iteration $i / $MAX_ITERATIONS"
  echo "========================================"
  run_step "$SCRIPT_DIR/prompts/improve_prototype.md" "Improve Prototype" "$i" "improve-${TIMESTAMP}-${i}"

  # Stop if no prototype needs improvement
  if [[ -f autoresearch-results/current_improve.md ]] && grep -q '^No prototype to improve\.$' autoresearch-results/current_improve.md; then
    echo "[$(date)] No prototype to improve. Exiting."
    break
  fi

  # Stop if target was reached
  if [[ -f autoresearch-results/current_improve.md ]] && grep -q '^Target reached\.$' autoresearch-results/current_improve.md; then
    echo "[$(date)] Target reached. Exiting."
    break
  fi
done
