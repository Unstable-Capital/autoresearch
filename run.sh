#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

usage() {
  echo "Usage: bash autoresearch/run.sh [--sequential] [processes...] [max_iterations]"
  echo ""
  echo "  processes:  research, prototype, evaluate, improve (default: research, prototype, evaluate)"
  echo "  max_iterations: number of pipeline loops (default: 100)"
  echo "  --sequential: run processes in order per loop iteration (default: concurrent)"
  echo ""
  echo "Examples:"
  echo "  bash autoresearch/run.sh                         # concurrent: research + prototype + evaluate"
  echo "  bash autoresearch/run.sh --sequential 3          # 3 sequential loops: research → prototype → evaluate"
  echo "  bash autoresearch/run.sh --sequential improve 5  # 5 sequential loops: improve only"
  echo "  bash autoresearch/run.sh research 5              # concurrent: research only, 5 iterations"
  echo "  bash autoresearch/run.sh prototype evaluate      # concurrent: prototype + evaluate"
  exit 1
}

# Parse arguments
PROCS=()
ITERATIONS=""
SEQUENTIAL=false
for arg in "$@"; do
  case "$arg" in
    --sequential) SEQUENTIAL=true ;;
    research|prototype|evaluate|improve) PROCS+=("$arg") ;;
    [0-9]*) ITERATIONS="$arg" ;;
    -h|--help) usage ;;
    *) echo "Unknown argument: $arg"; usage ;;
  esac
done

# Default to research + prototype + evaluate
if [[ ${#PROCS[@]} -eq 0 ]]; then
  PROCS=(research prototype evaluate)
fi

ITERATIONS=${ITERATIONS:-100}

echo "========================================"
echo "[$(date)] AutoResearch"
echo "  Processes: ${PROCS[*]}"
echo "  Iterations: $ITERATIONS"
echo "  Mode: $($SEQUENTIAL && echo "sequential" || echo "concurrent")"
echo "========================================"

if $SEQUENTIAL; then
  # Sequential: run each process in order, repeat for N iterations
  for i in $(seq 1 "$ITERATIONS"); do
    echo "========================================"
    echo "[$(date)] Pipeline loop $i / $ITERATIONS"
    echo "========================================"
    for proc in "${PROCS[@]}"; do
      echo "[$(date)] Running $proc..."
      bash "$SCRIPT_DIR/run_${proc}.sh" 1 || {
        echo "[$(date)] $proc exited with error, continuing pipeline"
      }
    done
  done
else
  # Concurrent: launch all processes in background
  PIDS=()
  for proc in "${PROCS[@]}"; do
    bash "$SCRIPT_DIR/run_${proc}.sh" "$ITERATIONS" &
    PIDS+=($!)
    echo "[$(date)] Launched $proc process (PID $!)"
  done

  FAILED=0
  for i in "${!PIDS[@]}"; do
    if ! wait "${PIDS[$i]}"; then
      echo "[$(date)] ${PROCS[$i]} process (PID ${PIDS[$i]}) exited with error"
      FAILED=1
    else
      echo "[$(date)] ${PROCS[$i]} process (PID ${PIDS[$i]}) completed"
    fi
  done
  exit "$FAILED"
fi
