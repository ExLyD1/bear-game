"""Bear Camp polar bear. Usage:
  .toolchain/venv/bin/python tools/blender/make_bear.py assets/models/bear.glb
Clips: idle, walk, flinch, death. About 1,200 triangles. Faces +Z in Godot.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import bpy
from helpers import (
    add_bone,
    add_clip,
    bind_mesh,
    blob,
    export_glb,
    join_parts,
    make_armature,
    material,
    reset_scene,
    sine,
    triangle_count,
    unmute_nla,
)

out = sys.argv[-1]
reset_scene()

FUR = material("fur", (0.60, 0.52, 0.40))
DARK = material("dark", (0.05, 0.04, 0.04))
MUZ = material("muzzle", (0.36, 0.29, 0.21))
parts: list = []

# Blender: bear faces -Y (becomes +Z in glTF)
blob("body", (0, 0.15, 1.0), (0.62, 0.95, 0.60), "spine", FUR, parts)
blob("hump", (0, -0.45, 1.2), (0.5, 0.5, 0.48), "spine", FUR, parts)
blob("rump", (0, 0.75, 0.98), (0.58, 0.5, 0.56), "spine", FUR, parts)
blob("head", (0, -1.2, 1.22), (0.36, 0.42, 0.34), "head", FUR, parts)
blob("snout", (0, -1.6, 1.12), (0.17, 0.25, 0.15), "head", MUZ, parts)
blob("nose", (0, -1.84, 1.16), (0.07, 0.05, 0.05), "head", DARK, parts, subdiv=1)
for side in (-1, 1):
    blob("ear", (side * 0.26, -1.05, 1.52), (0.11, 0.06, 0.11), "head", FUR, parts, subdiv=1)
    blob("eye", (side * 0.16, -1.53, 1.32), (0.04, 0.03, 0.045), "head", DARK, parts, subdiv=1)
    for foot, y in (("f", -0.5), ("b", 0.75)):
        bone = f"leg_{foot}{'l' if side < 0 else 'r'}"
        blob(bone, (side * 0.36, y, 0.5), (0.21, 0.24, 0.5), bone, FUR, parts)
        blob(bone + "p", (side * 0.36, y - 0.1, 0.1), (0.22, 0.3, 0.1), bone, FUR, parts)
        blob(bone + "c", (side * 0.36, y - 0.36, 0.07), (0.15, 0.06, 0.05), bone, DARK, parts, subdiv=1)

mesh = join_parts(parts, "Bear")
arm, rig = make_armature()
add_bone(arm, "root", (0, 0, 0), (0, 0, 0.3))
add_bone(arm, "spine", (0, 0.7, 1), (0, -0.7, 1.1), "root")
add_bone(arm, "head", (0, -0.8, 1.15), (0, -1.5, 1.2), "spine")
for side, key in ((-1, "l"), (1, "r")):
    for foot, y in (("f", -0.5), ("b", 0.75)):
        add_bone(arm, f"leg_{foot}{key}", (side * 0.36, y, 0.9), (side * 0.36, y, 0.05), "spine")
bind_mesh(mesh, rig)
pose = rig.pose.bones


def walk(t: float) -> None:
    for bone, phase in (("leg_fl", 0), ("leg_br", 0.1), ("leg_fr", 0.5), ("leg_bl", 0.6)):
        pose[bone].rotation_euler.x = 0.5 * sine(t + phase)
    pose["root"].location.y = 0.05 * sine(2 * t)
    pose["spine"].rotation_euler.y = 0.07 * sine(t)
    pose["head"].rotation_euler.x = 0.08 * sine(2 * t)


def idle(t: float) -> None:
    pose["head"].rotation_euler = (0.12 * sine(t), 0.0, 0.3 * sine(t))
    pose["spine"].rotation_euler.x = 0.02 * sine(t)


def flinch(t: float) -> None:
    # Snap to the extreme at once, then settle back.
    k = min(1.0, 0.4 + t * 5.0) if t < 0.12 else (1.0 - (t - 0.12) / 0.88) ** 1.6
    pose["root"].rotation_euler.x = -0.30 * k
    pose["spine"].rotation_euler.z = 0.22 * k
    pose["head"].rotation_euler = (-0.45 * k, 0.0, 0.55 * k)
    for bone in ("leg_fl", "leg_fr"):
        pose[bone].rotation_euler.x = -0.6 * k


def death(t: float) -> None:
    # Hop, flip onto the back and kick, before the body sinks.
    k = min(1.0, t / 0.4)
    e = 1 - (1 - k) ** 2
    hop = math.sin(math.pi * k) * 0.8
    roll = 2.9 * e
    pose["root"].rotation_euler.z = roll
    # Pivot about the middle of the body so it lands where it stood.
    pose["root"].location.y = 1.0 - math.cos(roll) - 0.35 * e + hop
    pose["root"].location.x = math.sin(roll)
    pose["head"].rotation_euler.x = 0.3 * e
    kick = 0.4 * sine(t * 3)
    for i, bone in enumerate(("leg_fl", "leg_fr", "leg_bl", "leg_br")):
        pose[bone].rotation_euler.x = (0.45 if i < 2 else -0.45) * e + (kick if i % 2 else -kick)
        pose[bone].rotation_euler.z = (0.4 if i % 2 else -0.4) * e


add_clip(rig, "walk", 24, walk)
add_clip(rig, "idle", 48, idle)
add_clip(rig, "flinch", 9, flinch, step=1)
add_clip(rig, "death", 20, death, step=1)
unmute_nla(rig)
print("TRIS", triangle_count(mesh))
export_glb(out)
