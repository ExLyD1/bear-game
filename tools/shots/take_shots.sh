#!/usr/bin/env bash
# Windowed screenshots under xvfb, then statistics. SPEC.md 5 and 16.3.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
if [[ -f "$ROOT/.toolchain/env.sh" ]]; then
  # shellcheck disable=SC1091
  . "$ROOT/.toolchain/env.sh"
fi
GODOT="${GODOT:-godot}"
PY="${BEAR_CAMP_PYTHON:-python3}"
mkdir -p "$ROOT/reports/shots"

run_shot() {
  local w="$1" h="$2"
  local method="${3:-mobile}"
  local driver="${4:-vulkan}"
  xvfb-run -a -s "-screen 0 1280x2600x24" \
    "$GODOT" --path "$ROOT" --windowed --resolution "${w}x${h}" \
    --fixed-fps 60 --rendering-method "$method" --rendering-driver "$driver" \
    -s tools/shots/take_shots.gd -- "width=${w}" "height=${h}"
}

rm -f "$ROOT"/reports/shots/*.png "$ROOT"/reports/shots/*.png.import
rm -rf "$ROOT/reports/shots/probe_swing"

shoot() {
  if ! run_shot "$1" "$2" mobile vulkan; then
    echo "Mobile/Vulkan screenshots failed at $1x$2; falling back to Compatibility" | tee -a "$ROOT/DECISIONS.md"
    run_shot "$1" "$2" gl_compatibility opengl3
  fi
}

shoot 1080 1920 &
first=$!
shoot 1080 2400 &
second=$!
wait "$first"
wait "$second"

"$PY" "$ROOT/tools/shots/stats.py"
echo "screenshots done"
