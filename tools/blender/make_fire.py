"""Bear Camp campfire. Usage:
  .toolchain/venv/bin/python tools/blender/make_fire.py assets/models/fire.glb
Stone ring, crossed logs and a tray for raw meat. Under 600 triangles.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from helpers import blob, box, export_glb, join_parts, material, reset_scene, triangle_count

out = sys.argv[-1]
reset_scene()

STONE = material("stone", (0.42, 0.44, 0.48))
LOG = material("log", (0.55, 0.32, 0.16))
EMBER = material("ember", (0.95, 0.42, 0.10))
parts: list = []

for i in range(8):
    angle = i * math.tau / 8.0
    blob(
        "stone_%d" % i,
        (math.cos(angle) * 0.72, math.sin(angle) * 0.72, 0.16),
        (0.22, 0.18, 0.14),
        "root",
        STONE,
        parts,
        subdiv=1,
    )

box("log_a", (0.0, 0.0, 0.28), (1.35, 0.26, 0.26), "root", LOG, parts)
box("log_b", (0.0, 0.0, 0.48), (0.26, 1.35, 0.26), "root", LOG, parts)
blob("ember", (0.0, 0.0, 0.34), (0.36, 0.36, 0.12), "root", EMBER, parts, subdiv=1)
# A shallow pan sits over the logs, so the fire reads as a cooking place from the game camera.
blob("pan", (0.0, 0.0, 0.64), (0.42, 0.42, 0.07), "root", STONE, parts, subdiv=1)
# The flame itself is animated in src/systems/fire.gd.
box("tray", (-1.3, -0.2, 0.36), (0.95, 0.75, 0.10), "root", LOG, parts)
for x in (-0.95, -1.65):
    for y in (-0.48, 0.08):
        box("tray_leg", (x, y, 0.16), (0.12, 0.12, 0.32), "root", LOG, parts)

mesh = join_parts(parts, "Fire")
print("TRIS", triangle_count(mesh))
export_glb(out)
