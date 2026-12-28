#!/bin/bash
# Runs Grok Build again and again until the game is finished.
#   bash tools/grok-loop.sh          start, or continue after any stop
#   Ctrl+C                           stop; finished features are already committed
#   MAX_ROUNDS=50 bash tools/...     change the limit (default 200)
# "Finished" is decided by tools/gate.py, not by the agent saying so.
set -u
cd "$(dirname "$0")/.." || exit 1
MAX_ROUNDS="${MAX_ROUNDS:-200}"
mkdir -p .run
command -v grok >/dev/null || { echo "The 'grok' command was not found. Install Grok Build and sign in first."; exit 1; }
command -v python3 >/dev/null || { echo "python3 was not found."; exit 1; }
# Keep the Mac awake while this script lives (the lid must stay open).
command -v caffeinate >/dev/null && caffeinate -ims -w $$ &

fingerprint() { git rev-parse HEAD 2>/dev/null; git status --porcelain | cksum; }

same=0; wait_s=60
for ((round = 1; round <= MAX_ROUNDS; round++)); do
  if ! grep -q '^- \[ \] F' PROGRESS.md && python3 tools/gate.py final > .run/final-gate.log 2>&1; then
    echo; echo "THE GAME IS FINISHED. Install dist/bear-camp.apk on your phone, then read REPORT.md."
    exit 0
  fi
  prompt=prompts/ITERATE.md
  [ "$same" -ge 3 ] && prompt=prompts/UNSTUCK.md
  if [ "$same" -ge 8 ]; then
    echo "No progress in 8 rounds. Stopping so your subscription is not wasted. Read BLOCKERS.md and .run/loop.log."
    exit 2
  fi
  before="$(fingerprint)"
  echo "=== round $round  $(date '+%F %T')  $prompt ===" | tee -a .run/loop.log
  grok --prompt-file "$prompt" --always-approve --no-auto-update \
    --deny "Bash(sudo *)" --deny "Bash(git push *)" --deny "Bash(git reset --hard *)" \
    --deny "Bash(rm -rf /*)" --deny "Bash(rm -rf ~*)" --deny "Bash(rm -rf \$HOME*)" \
    2>&1 | tee -a .run/loop.log
  code=${PIPESTATUS[0]}
  if [ "$code" -eq 130 ]; then echo "Stopped by you. Run the same command to continue."; exit 130; fi
  if [ "$code" -ne 0 ]; then
    # Usually a usage limit or the network. Wait longer each time, up to 30 minutes.
    echo "grok exited with code $code. Waiting ${wait_s}s, then trying again." | tee -a .run/loop.log
    sleep "$wait_s"; wait_s=$((wait_s * 2)); [ "$wait_s" -gt 1800 ] && wait_s=1800
    continue
  fi
  wait_s=60
  if [ "$before" = "$(fingerprint)" ]; then same=$((same + 1)); else same=0; fi
done
echo "Reached $MAX_ROUNDS rounds. Run the same command to continue."
exit 3
