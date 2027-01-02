"""Bear Camp campfire. Usage:
  .toolchain/venv/bin/python tools/blender/make_fire.py assets/models/fire.glb
Stone ring, crossed logs and a tray for raw meat. Under 600 triangles.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from helpers import blob, box, export_glb, join_parts, material, reset_scene, spindle, triangle_count

out = sys.argv[-1]
reset_scene()

STONE = material("stone", (0.42, 0.44, 0.48))
LOG = material("log", (0.20, 0.09, 0.04))
EMBER = material("ember", (0.95, 0.42, 0.10))
PAN = material("pan", (0.16, 0.15, 0.14))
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

spindle("log_a", (-1.05, -0.18, 0.28), (1.05, -0.18, 0.32), [(0, 0.15), (1, 0.17)], 7, "root", LOG, parts)
spindle("log_b", (0.18, -0.95, 0.46), (0.26, 0.95, 0.48), [(0, 0.14), (1, 0.16)], 7, "root", LOG, parts)
spindle("log_c", (-0.95, 0.28, 0.36), (0.55, 0.16, 0.40), [(0, 0.13), (1, 0.15)], 7, "root", LOG, parts)
blob("ember", (0.0, 0.0, 0.28), (0.26, 0.26, 0.08), "root", EMBER, parts, subdiv=1)
# The pan sits beside the logs, so the crossed wood stays visible under the flame.
blob("pan", (0.55, -0.55, 0.50), (0.34, 0.34, 0.06), "root", PAN, parts, subdiv=1)
box("pan_handle", (1.00, -0.55, 0.50), (0.30, 0.08, 0.05), "root", PAN, parts)
# The flame itself is animated in src/systems/fire.gd.
box("tray", (-1.3, -0.2, 0.36), (0.95, 0.75, 0.10), "root", LOG, parts)
for x in (-0.95, -1.65):
    for y in (-0.48, 0.08):
        box("tray_leg", (x, y, 0.16), (0.12, 0.12, 0.32), "root", LOG, parts)

mesh = join_parts(parts, "Fire")
print("TRIS", triangle_count(mesh))
export_glb(out)
