#!/usr/bin/env bash
# Rebuild every generated scene. Safe to run twice.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
if [[ -f "$ROOT/.toolchain/env.sh" ]]; then
  # shellcheck disable=SC1091
  . "$ROOT/.toolchain/env.sh"
fi
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path "$ROOT" -s tools/build/build_input.gd
"$GODOT" --headless --path "$ROOT" -s tools/build/build_player.gd
"$GODOT" --headless --path "$ROOT" -s tools/build/build_main.gd
"$GODOT" --headless --path "$ROOT" --import
echo "scenes rebuilt"
