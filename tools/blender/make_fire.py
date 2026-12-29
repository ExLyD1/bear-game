"""Bear Camp campfire. Usage:
  .toolchain/venv/bin/python tools/blender/make_fire.py assets/models/fire.glb
Stone ring, crossed logs and a pan. Under 600 triangles.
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
PAN = material("pan", (0.28, 0.28, 0.30))
EMBER = material("ember", (0.95, 0.42, 0.10))
FLAME = material("flame", (0.98, 0.62, 0.16))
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

box("log_a", (0.0, 0.0, 0.22), (1.15, 0.16, 0.16), "root", LOG, parts)
box("log_b", (0.0, 0.0, 0.34), (0.16, 1.15, 0.16), "root", LOG, parts)
blob("ember", (0.0, 0.0, 0.28), (0.36, 0.36, 0.16), "root", EMBER, parts, subdiv=1)
blob("flame", (0.0, 0.0, 1.08), (0.40, 0.40, 0.70), "root", FLAME, parts, subdiv=1)
blob("pan", (0.0, 0.0, 0.46), (0.34, 0.34, 0.06), "root", PAN, parts, subdiv=1)

mesh = join_parts(parts, "Fire")
print("TRIS", triangle_count(mesh))
export_glb(out)
