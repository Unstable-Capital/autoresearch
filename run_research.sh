#!/bin/bash
source "$(cd "$(dirname "$0")" && pwd)/_common.sh"

RUN_LOG="autoresearch-results/logs/research-run.log"
exec > >(tee -a "$RUN_LOG") 2>&1

for i in $(seq 1 "$MAX_ITERATIONS"); do
  TIMESTAMP=$(date +%Y%m%d-%H%M%S)
  echo "========================================"
  echo "[$(date)] Research — Iteration $i / $MAX_ITERATIONS"
  echo "========================================"
  run_step "$SCRIPT_DIR/prompts/research.md" "Research" "$i" "research-${TIMESTAMP}-${i}"
done
