"""Bear Camp meat steak. Usage:
  .toolchain/venv/bin/python tools/blender/make_meat.py assets/models/meat.glb
A thick slab with a pale fat rim, so a stack reads as one solid tower. Under 80 triangles.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from helpers import export_glb, join_parts, material, reset_scene, solid, triangle_count

out = sys.argv[-1]
reset_scene()

MEAT = material("meat", (0.85, 0.26, 0.31))
RIM = material("rim", (0.96, 0.85, 0.82))
parts: list = []
SIDES = 8
HEIGHT = 0.34


def slab(name, rings, mat):
    """rings: (z, radius scale). A slightly lopsided oval reads as a cut of meat."""
    verts, faces = [], []
    for z, r in rings:
        for i in range(SIDES):
            a = (i + 0.5) * math.tau / SIDES
            wobble = 1.0 + 0.10 * math.cos(a) * math.sin(2 * a + 0.6)
            verts.append((math.cos(a) * 0.34 * r * wobble, math.sin(a) * 0.25 * r * wobble, z))
    for k in range(len(rings) - 1):
        for i in range(SIDES):
            j = (i + 1) % SIDES
            faces.append((k * SIDES + i, k * SIDES + j, (k + 1) * SIDES + j, (k + 1) * SIDES + i))
    faces.append(tuple(range(SIDES)))
    faces.append(tuple(range((len(rings) - 1) * SIDES, len(rings) * SIDES)))
    solid(name, verts, faces, "root", mat, parts)


slab("rim", [(0.06, 1.10), (0.16, 1.10)], RIM)
slab("steak", [(0.0, 0.98), (HEIGHT - 0.06, 0.98), (HEIGHT, 0.86)], MEAT)
mesh = join_parts(parts, "Meat")
print("TRIS", triangle_count(mesh))
export_glb(out)
