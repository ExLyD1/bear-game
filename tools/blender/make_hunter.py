"""Bear Camp hunter / worker body. Usage:
  .toolchain/venv/bin/python tools/blender/make_hunter.py assets/models/hunter.glb
Clips: idle, run, swing, swing_run, carry_idle, carry_run, hire_wave. Faces +Z in Godot.
Poses are written in model axes: -Y forward, +Z up, +X the spear side.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import bpy  # noqa: F401  (loads mathutils)
from mathutils import Matrix, Vector

from helpers import (
    add_clip,
    bind_mesh,
    blob,
    box,
    export_glb,
    join_parts,
    make_armature,
    material,
    reset_scene,
    shift,
    sine,
    spindle,
    triangle_count,
    turn,
    unmute_nla,
    upright_bone,
)

out = sys.argv[-1]
reset_scene()

PARKA = material("parka", (0.04, 0.22, 0.70))
FUR = material("fur", (0.86, 0.88, 0.90))
SKIN = material("skin", (0.86, 0.62, 0.46))
DARK = material("dark", (0.07, 0.06, 0.06))
WOOD = material("wood", (0.30, 0.14, 0.06))
PACK = material("pack", (0.55, 0.27, 0.09))
BOOT = material("boot", (0.14, 0.09, 0.07))
STEEL = material("steel", (0.78, 0.84, 0.90), 0.35)
parts: list = []

SHOULDER = 0.30, 0.0, 1.12
ARM_LEN = 0.44
# The stack rests on this shelf. Config.CARRY stack_base / stack_back mirror it.
SHELF_Y, SHELF_Z = 0.40, 1.30
GRIP = Vector((0.40, -0.10, 0.80))
REACH = 1.14  # grip to blade tip; long enough to meet a bear the hunter stands beside

blob("torso", (0, 0.0, 1.00), (0.29, 0.22, 0.30), "spine", PARKA, parts)
blob("hips", (0, 0.02, 0.78), (0.22, 0.17, 0.09), "spine", PARKA, parts)
blob("belt", (0, 0.0, 0.72), (0.27, 0.215, 0.06), "spine", BOOT, parts, subdiv=1)
blob("hood", (0, 0.03, 1.40), (0.27, 0.25, 0.23), "head", FUR, parts)
blob("hood_cap", (0, 0.08, 1.46), (0.25, 0.23, 0.20), "head", PARKA, parts)
blob("head", (0, -0.10, 1.36), (0.17, 0.16, 0.16), "head", SKIN, parts)
for side in (-1, 1):
    blob("eye", (side * 0.07, -0.25, 1.39), (0.03, 0.02, 0.035), "head", DARK, parts, subdiv=1)
    arm = "arm_l" if side < 0 else "arm_r"
    x = side * SHOULDER[0]
    blob(arm, (x, 0.0, 0.93), (0.13, 0.13, 0.27), arm, PARKA, parts)
    blob(arm + "h", (x, 0.0, SHOULDER[2] - ARM_LEN), (0.10, 0.10, 0.10), arm, BOOT, parts, subdiv=1)
    leg = "leg_l" if side < 0 else "leg_r"
    blob(leg, (side * 0.14, 0.02, 0.34), (0.11, 0.12, 0.24), leg, PARKA, parts)
    blob(leg + "b", (side * 0.18, -0.08, 0.08), (0.20, 0.28, 0.14), leg, BOOT, parts, subdiv=1)

# Pack with a flat wooden shelf on top, so the first steak sits on something.
blob("pack", (0, 0.33, 0.96), (0.25, 0.17, 0.34), "spine", PACK, parts)
box("shelf", (0, SHELF_Y, SHELF_Z - 0.04), (0.44, 0.30, 0.08), "spine", WOOD, parts)
for side in (-1, 1):
    box("post", (side * 0.15, SHELF_Y, 1.02), (0.07, 0.2, 0.52), "spine", WOOD, parts)
    box("strap", (side * 0.15, -0.20, 1.02), (0.07, 0.06, 0.36), "spine", PACK, parts)


def along(d: float):
    return tuple(GRIP + Vector((0, -d, 0)))


spindle("shaft", along(-0.36), along(REACH - 0.34), [(0, 0.08), (1, 0.08)], 6, "spear", WOOD, parts)
spindle("wrap", along(REACH - 0.46), along(REACH - 0.34), [(0, 0.095), (1, 0.095)], 6, "spear", PACK, parts)
spindle("blade", along(REACH - 0.42), along(REACH), [(0, 0.08), (0.32, 0.36), (1, 0.0)], 4, "spear", STEEL, parts, flat=0.22)

mesh = join_parts(parts, "Hunter")
arm, rig = make_armature()
HIPS = Vector((0, 0, 0.58))
upright_bone(arm, "root", (0, 0, 0))
upright_bone(arm, "spine", tuple(HIPS), "root")
upright_bone(arm, "head", (0, 0, 1.22), "spine")
upright_bone(arm, "arm_l", (-SHOULDER[0], 0, SHOULDER[2]), "spine")
upright_bone(arm, "arm_r", SHOULDER, "spine")
upright_bone(arm, "leg_l", (-0.13, 0, 0.58), "root")
upright_bone(arm, "leg_r", (0.13, 0, 0.58), "root")
upright_bone(arm, "spear", tuple(GRIP), "root")
bind_mesh(mesh, rig)
pose = rig.pose.bones
for bone in pose:
    m = bone.bone.matrix_local.to_3x3()
    assert (m @ Vector((0, 0, 1)) - Vector((0, -1, 0))).length < 1e-4, m


def rx(a):
    return Matrix.Rotation(a, 3, "X")


def rz(a):
    return Matrix.Rotation(a, 3, "Z")


def heading(yaw_deg: float, pitch_deg: float) -> Vector:
    """yaw 0 is forward, +90 points out to the spear side."""
    y, p = math.radians(yaw_deg), math.radians(pitch_deg)
    return Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))


def body(lean=0.0, twist=0.0, lift=0.0, lunge=0.0):
    """lean > 0 bends forward, twist > 0 turns the chest toward the spear side."""
    rot = rz(twist) @ rx(lean)
    shift(pose["root"], (0, -lunge, lift))
    turn(pose["spine"], rot)
    return rot


def legs(left, right):
    # Outward swing so the boots show beside the shortened coat from the high camera.
    turn(pose["leg_l"], rz(0.62 * left) @ rx(-left))
    turn(pose["leg_r"], rz(-0.62 * right) @ rx(-right))


def arm_to(name, direction, rot):
    """Point an arm along a model-space direction."""
    local = rot.transposed() @ Vector(direction).normalized()
    turn(pose[name], Vector((0, 0, -1)).rotation_difference(local).to_matrix())


def hold(rot, hand_dir, spear_dir, slide=0.0):
    shoulder = HIPS + rot @ (Vector(SHOULDER) - HIPS)
    d = Vector(hand_dir).normalized()
    arm_to("arm_r", d, rot)
    s = Vector(spear_dir).normalized()
    grip = shoulder + d * ARM_LEN + s * slide
    shift(pose["spear"], grip - GRIP)
    # Keep the flat of the blade facing up so it reads from the high camera.
    fwd = s
    side = fwd.cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > 1e-3 else Vector((-1, 0, 0))
    up = side.cross(fwd)
    # Rest frame: forward -Y, side -X, up +Z.
    turn(pose["spear"], Matrix((-side, -fwd, up)).transposed())


REST_HAND = heading(28, -8)
REST_SPEAR = heading(34, -6)


def idle(t: float) -> None:
    rot = body(lean=0.03 * sine(t), lift=0.0)
    turn(pose["head"], rz(0.12 * sine(t)))
    arm_to("arm_l", (-0.3, -0.1 + 0.06 * sine(t), -1), rot)
    hold(rot, heading(48, 18), heading(52, 22))


def stride(t: float, lean: float):
    s = sine(t)
    rot = body(lean=lean, twist=0.62 * s, lift=0.36 * abs(sine(t + 0.25)))
    legs(3.4 * s, -3.4 * s)
    return rot, s


def run(t: float) -> None:
    rot, s = stride(t, 0.22)
    arm_to("arm_l", (-0.55, 1.25 * s, -0.55), rot)
    hold(rot, (0.38, -0.12 - 0.16 * s, -0.55), heading(46, 24 + 5 * s))


# t, lean, twist, lunge, lift, hand yaw, hand pitch, spear yaw, spear pitch, slide, stride
# Contact lands at Config.COMBAT damage_at, with the blade toward the bear.
# Clip time = damage_at / swing_interval = 0.18 / 0.62.
KEYS = [
    (0.00, 0.00, 0.00, 0.00, 0.00, 135, -60, 25, 30, 0.00, 0.00),
    (0.10, -0.10, 0.55, -0.05, 0.06, 80, 42, 115, 62, -0.05, -0.32),   # windup, spear high and out
    (0.16, -0.10, 0.58, -0.06, 0.06, 84, 44, 118, 64, -0.05, -0.34),   # hold
    (0.27, 0.12, -0.24, 0.30, 0.02, -18, 8, -50, 28, 0.32, 0.42),    # contact, blade across the bear at chest height
    (0.44, 0.12, -0.24, 0.30, 0.02, -18, 8, -50, 28, 0.32, 0.42),    # hold the blade on the bear
    (0.52, 0.08, -0.16, 0.08, 0.00, -16, 8, -46, 28, 0.04, 0.36),     # follow-through
    (0.66, 0.06, -0.22, 0.06, 0.00, -16, 2, -64, 16, 0.00, 0.36),      # hold
    (0.80, 0.04, -0.08, 0.03, 0.00, 40, -28, 5, 20, 0.00, 0.15),
    (1.00, 0.00, 0.00, 0.00, 0.00, 135, -60, 25, 30, 0.00, 0.00),
]


def swing(t: float, running: bool = False) -> None:
    for a, b in zip(KEYS, KEYS[1:]):
        if t <= b[0]:
            break
    k = (t - a[0]) / (b[0] - a[0])
    if b[0] == 0.14:
        k = k * k * (3 - 2 * k)
    elif b[0] == 0.54:
        k = 1 - (1 - k) ** 2
    lean, twist, lunge, lift, hy, hp, sy, sp, slide, st = [p + (q - p) * k for p, q in zip(a[1:], b[1:])]
    rot = body(lean, twist, lift, lunge)
    turn(pose["head"], rz(-twist * 0.7) @ rx(-lean * 0.6))
    if running:
        legs(0.8 * sine(t * 2), -0.8 * sine(t * 2))
    else:
        legs(st, -st)
    arm_to("arm_l", rz(twist) @ Vector((-0.45, -0.3 + twist * 0.6, -0.8)), rot)
    hold(rot, heading(hy, hp), heading(sy, sp), slide)


def carry_idle(t: float) -> None:
    rot = body(lean=0.06)
    turn(pose["head"], rz(0.08 * sine(t)))
    arm_to("arm_l", (-0.45, -0.5, -0.7), rot)
    hold(rot, (0.38, -0.14, -0.52), heading(50, 26))


def carry_run(t: float) -> None:
    s = sine(t)
    rot = body(lean=0.08, twist=0.36 * s, lift=0.16 * abs(s))
    legs(1.70 * s, -1.70 * s)
    arm_to("arm_l", (-0.5, 0.9 * s - 0.15, -0.6), rot)
    hold(rot, (0.38, -0.12 - 0.10 * s, -0.52), heading(48, 24 + 4 * s))


def hire_wave(t: float) -> None:
    rot = body()
    arm_to("arm_l", (-0.6 + 0.35 * sine(t * 2), -0.1, 0.8), rot)
    hold(rot, heading(48, 18), heading(52, 22))


add_clip(rig, "idle", 48, idle)
add_clip(rig, "run", 14, run, step=1)
add_clip(rig, "swing", 24, swing, step=1)
add_clip(rig, "swing_run", 24, lambda t: swing(t, True), step=1)
add_clip(rig, "carry_idle", 48, carry_idle)
add_clip(rig, "carry_run", 14, carry_run, step=1)
add_clip(rig, "hire_wave", 24, hire_wave)
unmute_nla(rig)
print("TRIS", triangle_count(mesh))
export_glb(out)
