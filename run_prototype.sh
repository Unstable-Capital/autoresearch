#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/_common.sh"

RUN_LOG="autoresearch-results/logs/prototype-run.log"
exec > >(tee -a "$RUN_LOG") 2>&1

for i in $(seq 1 "$MAX_ITERATIONS"); do
  TIMESTAMP=$(date +%Y%m%d-%H%M%S)
  echo "========================================"
  echo "[$(date)] Prototype — Iteration $i / $MAX_ITERATIONS"
  echo "========================================"
  run_step "$SCRIPT_DIR/prompts/plan_prototype.md" "Plan Prototype" "$i" "prototype-${TIMESTAMP}-${i}-1-plan"

  if [[ -f autoresearch-results/current_idea.md ]]; then
    echo "----------------------------------------"
    cat autoresearch-results/current_idea.md
    echo "----------------------------------------"
  fi

  # Stop if no ideas are available to prototype
  if [[ -f autoresearch-results/current_idea.md ]] && grep -q '^No ideas available\.$' autoresearch-results/current_idea.md; then
    echo "[$(date)] No ideas available to prototype. Exiting."
    break
  fi

  run_step "$SCRIPT_DIR/prompts/do_prototype.md" "Do Prototype" "$i" "prototype-${TIMESTAMP}-${i}-2-do"
done
