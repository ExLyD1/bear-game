"""Bear Camp meat steak. Usage:
  .toolchain/venv/bin/python tools/blender/make_meat.py assets/models/meat.glb
A thick steak with a pale rim, readable from the game camera.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from helpers import blob, export_glb, join_parts, material, reset_scene, triangle_count

out = sys.argv[-1]
reset_scene()

MEAT = material("meat", (0.62, 0.16, 0.14))
RIM = material("rim", (0.86, 0.62, 0.48))
parts: list = []
blob("steak", (0, 0, 0.08), (0.28, 0.18, 0.08), "root", MEAT, parts, subdiv=1)
blob("rim", (0, 0, 0.05), (0.32, 0.21, 0.04), "root", RIM, parts, subdiv=1)
mesh = join_parts(parts, "Meat")
print("TRIS", triangle_count(mesh))
export_glb(out)
