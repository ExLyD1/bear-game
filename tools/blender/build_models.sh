#!/usr/bin/env bash
# Generate every Bear Camp model that currently has a generator.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
PY="${BEAR_CAMP_PYTHON:-$ROOT/.toolchain/venv/bin/python}"
mkdir -p "$ROOT/assets/models"
"$PY" "$ROOT/tools/blender/make_bear.py" "$ROOT/assets/models/bear.glb"
"$PY" "$ROOT/tools/blender/make_hunter.py" "$ROOT/assets/models/hunter.glb"
"$PY" "$ROOT/tools/blender/make_meat.py" "$ROOT/assets/models/meat.glb"
"$PY" "$ROOT/tools/blender/make_fire.py" "$ROOT/assets/models/fire.glb"
echo "models built"
