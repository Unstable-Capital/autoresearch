#!/bin/bash
# Shared configuration and utilities for autoresearch process scripts.
# Source this file — do not execute directly.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Configuration
MAX_ITERATIONS=${1:-100}
EFFORT=${EFFORT:-max}
MODEL=${MODEL:-}
FALLBACK_MODEL=${FALLBACK_MODEL:-}
RETRY_DELAY=60
HANG_TIMEOUT=${HANG_TIMEOUT:-120}  # Kill claude if result written but process hasn't exited after this many seconds
INACTIVITY_TIMEOUT=${INACTIVITY_TIMEOUT:-600}  # Kill claude if log file stops growing for this long (mid-session stall)

cd "$PROJECT_DIR"
mkdir -p autoresearch-results/logs

run_step() {
  local prompt_file="$1" step_name="$2" iteration="$3" log_name="$4"
  local log_file="autoresearch-results/logs/${log_name}.log"
  local session_id=""

  local base_flags=(--dangerously-skip-permissions --effort "$EFFORT" --output-format stream-json --verbose)
  [[ -n "$MODEL" ]] && base_flags+=(--model "$MODEL")
  [[ -n "$FALLBACK_MODEL" ]] && base_flags+=(--fallback-model "$FALLBACK_MODEL")

  while true; do
    echo "[$(date)] $step_name → $log_file"

    # Run claude in background so we can monitor for hangs
    local claude_pid
    if [[ -n "$session_id" ]]; then
      claude --resume "$session_id" -p "Continue. You were interrupted by a rate limit." \
        "${base_flags[@]}" >> "$log_file" 2>&1 &
      claude_pid=$!
    else
      claude -p "$(cat "$prompt_file")" --name "autoresearch #$iteration: $step_name" \
        "${base_flags[@]}" > "$log_file" 2>&1 &
      claude_pid=$!
    fi

    # Wait for process to exit, but monitor for hangs
    local result_seen=0
    local result_seen_at=0
    local prev_size=0
    local last_growth_at
    last_growth_at=$(date +%s)
    while kill -0 "$claude_pid" 2>/dev/null; do
      local cur_size now
      cur_size=$(wc -c < "$log_file" 2>/dev/null || echo 0)
      now=$(date +%s)

      if [[ "$cur_size" -ne "$prev_size" ]]; then
        last_growth_at=$now
      fi

      # Check for post-completion hang: result written but process won't exit
      if [[ $result_seen -eq 0 ]] && [[ "$cur_size" -eq "$prev_size" ]] && [[ "$cur_size" -gt 0 ]]; then
        local last_line
        last_line=$(tail -1 "$log_file" 2>/dev/null)
        if echo "$last_line" | grep -q '"type":"result"' && ! echo "$last_line" | grep -q '"is_error":true'; then
          result_seen=1
          result_seen_at=$now
          echo "[$(date)] $step_name final success result detected, waiting for process exit..."
        fi
      fi
      prev_size=$cur_size

      if [[ $result_seen -eq 1 ]]; then
        local elapsed=$(( now - result_seen_at ))
        if (( elapsed > HANG_TIMEOUT )); then
          echo "[$(date)] $step_name process hung after result (${elapsed}s). Killing PID $claude_pid."
          kill "$claude_pid" 2>/dev/null || true
          wait "$claude_pid" 2>/dev/null || true
          break
        fi
      fi

      # Check for mid-session stall: no log output for INACTIVITY_TIMEOUT seconds
      local inactive=$(( now - last_growth_at ))
      if (( inactive > INACTIVITY_TIMEOUT )); then
        echo "[$(date)] $step_name no output for ${inactive}s. Killing PID $claude_pid for retry."
        kill "$claude_pid" 2>/dev/null || true
        wait "$claude_pid" 2>/dev/null || true
        break
      fi

      sleep 5
    done

    # Reap the process if it exited normally
    wait "$claude_pid" 2>/dev/null || true

    # Check for rate limit rejection
    local last_result
    last_result=$(grep '"type":"result"' "$log_file" | tail -1)
    if grep -q '"status":"rejected"' "$log_file" && echo "$last_result" | grep -q '"is_error":true'; then
      session_id=$(echo "$last_result" | sed 's/.*"session_id":"\([^"]*\)".*/\1/')
      local resets_at
      resets_at=$(grep '"status":"rejected"' "$log_file" | tail -1 | sed 's/.*"resetsAt":\([0-9]*\).*/\1/')
      local now wait_secs
      now=$(date +%s)
      wait_secs=$(( resets_at - now + 60 ))
      if (( wait_secs > 0 )); then
        echo "[$(date)] $step_name rate-limited. Waiting ${wait_secs}s (until $(date -d "@$resets_at" 2>/dev/null || date -r "$resets_at" 2>/dev/null || echo "epoch $resets_at") + 60s)..."
        sleep "$wait_secs"
      fi
      continue
    fi

    # Check for success (result line exists and is not an error)
    if echo "$last_result" | grep -q '"type":"result"' && ! echo "$last_result" | grep -q '"is_error":true'; then
      break
    fi

    # Other failure — retry fresh
    session_id=""
    echo "[$(date)] $step_name failed, retrying in ${RETRY_DELAY}s..."
    sleep "$RETRY_DELAY"
  done
}
