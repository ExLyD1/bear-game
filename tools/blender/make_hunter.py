"""Bear Camp hunter / worker body. Usage:
  .toolchain/venv/bin/python tools/blender/make_hunter.py assets/models/hunter.glb
Clips: idle, run, swing, carry_idle, carry_run, hire_wave. Faces +Z in Godot.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from helpers import (
    add_bone,
    add_clip,
    bind_mesh,
    blob,
    box,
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

PARKA = material("parka", (0.07, 0.20, 0.52))
FUR = material("fur", (0.86, 0.90, 0.94))
SKIN = material("skin", (0.86, 0.68, 0.52))
DARK = material("dark", (0.08, 0.07, 0.07))
WOOD = material("wood", (0.54, 0.35, 0.20))
PACK = material("pack", (0.22, 0.28, 0.38))
BOOT = material("boot", (0.16, 0.12, 0.10))
parts: list = []

# Faces -Y in Blender.
blob("torso", (0, 0.02, 0.95), (0.28, 0.20, 0.34), "spine", PARKA, parts)
blob("hips", (0, 0.04, 0.62), (0.24, 0.18, 0.16), "spine", PARKA, parts)
blob("hood", (0, 0.02, 1.38), (0.26, 0.24, 0.22), "head", FUR, parts)
blob("head", (0, -0.06, 1.32), (0.18, 0.18, 0.18), "head", SKIN, parts)
blob("nose", (0, -0.22, 1.30), (0.04, 0.05, 0.04), "head", SKIN, parts, subdiv=1)
for side in (-1, 1):
    blob("eye", (side * 0.07, -0.20, 1.36), (0.03, 0.02, 0.03), "head", DARK, parts, subdiv=1)
    arm = "arm_l" if side < 0 else "arm_r"
    blob(arm, (side * 0.30, 0.00, 0.98), (0.14, 0.13, 0.30), arm, PARKA, parts)
    blob(arm + "h", (side * 0.34, -0.04, 0.70), (0.09, 0.09, 0.09), arm, SKIN, parts, subdiv=1)
    leg = "leg_l" if side < 0 else "leg_r"
    blob(leg, (side * 0.12, 0.02, 0.34), (0.11, 0.12, 0.28), leg, PARKA, parts)
    blob(leg + "b", (side * 0.12, -0.04, 0.08), (0.12, 0.16, 0.08), leg, BOOT, parts)

blob("pack", (0, 0.28, 1.00), (0.22, 0.12, 0.26), "spine", PACK, parts)
box("spear", (0.42, -0.22, 0.69), (0.08, 0.08, 0.70), "arm_r", WOOD, parts)
blob("spear_tip", (0.42, -0.22, 1.08), (0.12, 0.12, 0.17), "arm_r", DARK, parts, subdiv=1)

mesh = join_parts(parts, "Hunter")
arm, rig = make_armature()
add_bone(arm, "root", (0, 0, 0), (0, 0, 0.2))
add_bone(arm, "spine", (0, 0, 0.55), (0, 0, 1.15), "root")
add_bone(arm, "head", (0, 0, 1.15), (0, -0.1, 1.50), "spine")
add_bone(arm, "arm_l", (-0.22, 0, 1.10), (-0.42, 0, 0.70), "spine")
add_bone(arm, "arm_r", (0.22, 0, 1.10), (0.42, 0, 0.70), "spine")
add_bone(arm, "leg_l", (-0.12, 0, 0.55), (-0.12, 0, 0.05), "root")
add_bone(arm, "leg_r", (0.12, 0, 0.55), (0.12, 0, 0.05), "root")
bind_mesh(mesh, rig)
pose = rig.pose.bones


def idle(t: float) -> None:
    pose["head"].rotation_euler.z = 0.08 * sine(t)
    pose["spine"].rotation_euler.x = 0.03 * sine(t)
    pose["arm_l"].rotation_euler.x = 0.06 * sine(t)
    # Hold the spear along the right hip, tip forward, so it does not read as a plank.
    pose["arm_r"].rotation_euler.x = 0.55 + 0.04 * sine(t + 0.5)
    pose["arm_r"].rotation_euler.z = -0.22


def run(t: float) -> None:
    pose["leg_l"].rotation_euler.x = 0.55 * sine(t)
    pose["leg_r"].rotation_euler.x = 0.55 * sine(t + 0.5)
    pose["arm_l"].rotation_euler.x = 0.45 * sine(t + 0.5)
    pose["arm_r"].rotation_euler.x = 0.55 + 0.18 * sine(t)
    pose["arm_r"].rotation_euler.z = -0.22
    pose["root"].location.z = 0.04 * abs(sine(2 * t))
    pose["spine"].rotation_euler.x = 0.08


def swing(t: float) -> None:
    # Clip length is 0.75 s. Combat stills seek 0.22 s and 0.37 s, which land at
    # t 0.29 and t 0.49. Hold the readable poses across those seeks.
    # Windup: long shaft cocked onto the open snow, hunter's right (gallery g_06).
    # Strike: shaft reaches the bear's near flank and stops there.
    rest = (0.55, 0.0, -0.22)
    windup = (0.92, -0.48, 1.05)
    strike = (0.22, -0.08, -0.72)
    follow = (0.32, 0.22, -0.48)
    if t < 0.24:
        k = t / 0.24
        _arm_lerp(rest, windup, k)
        pose["spine"].rotation_euler.y = 0.26 * k
        pose["spine"].rotation_euler.x = -0.12 * k
        pose["root"].rotation_euler.y = 0.20 * k
        pose["arm_l"].rotation_euler.x = -0.30 * k
        pose["leg_l"].rotation_euler.x = 0.12 * k
        pose["leg_r"].rotation_euler.x = -0.08 * k
    elif t < 0.36:
        _arm_lerp(windup, windup, 1.0)
        pose["spine"].rotation_euler.y = 0.26
        pose["spine"].rotation_euler.x = -0.12
        pose["root"].rotation_euler.y = 0.20
        pose["arm_l"].rotation_euler.x = -0.30
        pose["leg_l"].rotation_euler.x = 0.12
        pose["leg_r"].rotation_euler.x = -0.08
    elif t < 0.42:
        k = (t - 0.36) / 0.06
        _arm_lerp(windup, strike, k)
        pose["spine"].rotation_euler.y = 0.26 - 0.42 * k
        pose["spine"].rotation_euler.x = -0.12 + 0.28 * k
        pose["root"].rotation_euler.y = 0.20 - 0.32 * k
        pose["arm_l"].rotation_euler.x = -0.30 + 0.50 * k
        pose["leg_l"].rotation_euler.x = 0.12 - 0.20 * k
        pose["leg_r"].rotation_euler.x = -0.08 + 0.14 * k
    elif t < 0.52:
        _arm_lerp(strike, strike, 1.0)
        pose["spine"].rotation_euler.y = -0.16
        pose["spine"].rotation_euler.x = 0.16
        pose["root"].rotation_euler.y = -0.12
        pose["arm_l"].rotation_euler.x = 0.20
    elif t < 0.64:
        k = (t - 0.52) / 0.12
        _arm_lerp(strike, follow, k)
        pose["spine"].rotation_euler.y = -0.16 + 0.06 * k
        pose["spine"].rotation_euler.x = 0.16 - 0.06 * k
        pose["root"].rotation_euler.y = -0.12
        pose["arm_l"].rotation_euler.x = 0.20
    else:
        k = (t - 0.64) / 0.36
        _arm_lerp(follow, rest, k)
        pose["spine"].rotation_euler.y = -0.10 * (1.0 - k)
        pose["spine"].rotation_euler.x = 0.10 * (1.0 - k)
        pose["root"].rotation_euler.y = -0.12 * (1.0 - k)
        pose["arm_l"].rotation_euler.x = 0.20 * (1.0 - k)


def _arm_lerp(a: tuple[float, float, float], b: tuple[float, float, float], k: float) -> None:
    pose["arm_r"].rotation_euler.x = a[0] + (b[0] - a[0]) * k
    pose["arm_r"].rotation_euler.y = a[1] + (b[1] - a[1]) * k
    pose["arm_r"].rotation_euler.z = a[2] + (b[2] - a[2]) * k


def carry_idle(t: float) -> None:
    idle(t)
    pose["spine"].rotation_euler.x = -0.28
    pose["arm_l"].rotation_euler.x = 0.85
    pose["arm_l"].rotation_euler.z = 0.35
    pose["arm_r"].rotation_euler.x = 0.55
    pose["arm_r"].rotation_euler.z = -0.22


def carry_run(t: float) -> None:
    run(t)
    pose["spine"].rotation_euler.x = -0.24
    pose["arm_l"].rotation_euler.x = 0.80
    pose["arm_l"].rotation_euler.z = 0.30
    pose["arm_r"].rotation_euler.x = 0.55 + 0.18 * sine(t)
    pose["arm_r"].rotation_euler.z = -0.22


def hire_wave(t: float) -> None:
    pose["arm_r"].rotation_euler.z = -1.4
    pose["arm_r"].rotation_euler.x = 0.4 * sine(t * 2.0)
    pose["head"].rotation_euler.z = 0.1 * sine(t)


add_clip(rig, "idle", 48, idle)
add_clip(rig, "run", 24, run)
add_clip(rig, "swing", 18, swing, step=1)
add_clip(rig, "carry_idle", 48, carry_idle)
add_clip(rig, "carry_run", 24, carry_run)
add_clip(rig, "hire_wave", 24, hire_wave)
unmute_nla(rig)
print("TRIS", triangle_count(mesh))
export_glb(out)
