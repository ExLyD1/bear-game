"""Shared Blender helpers for Bear Camp models. bpy 5.3.1, Python 3.13."""
from __future__ import annotations

import math
from typing import Callable, Iterable

import bpy


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name: str, color: tuple[float, float, float], roughness: float = 0.9):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def blob(
    name: str,
    loc: tuple[float, float, float],
    scale: tuple[float, float, float],
    bone: str,
    mat,
    parts: list,
    subdiv: int = 2,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
):
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=subdiv, radius=1, location=loc, rotation=rot
    )
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    group = obj.vertex_groups.new(name=bone)
    group.add(range(len(obj.data.vertices)), 1, "REPLACE")
    parts.append(obj)
    return obj


def box(
    name: str,
    loc: tuple[float, float, float],
    scale: tuple[float, float, float],
    bone: str,
    mat,
    parts: list,
):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    obj.data.materials.append(mat)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    group = obj.vertex_groups.new(name=bone)
    group.add(range(len(obj.data.vertices)), 1, "REPLACE")
    parts.append(obj)
    return obj


def join_parts(parts: list, name: str):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    mesh = bpy.context.object
    mesh.name = name
    return mesh


def make_armature(name: str = "Rig"):
    arm = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, arm)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    return arm, rig


def add_bone(arm, name: str, head, tail, parent: str | None = None) -> None:
    bone = arm.edit_bones.new(name)
    bone.head = head
    bone.tail = tail
    if parent:
        bone.parent = arm.edit_bones[parent]


def bind_mesh(mesh, rig) -> None:
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.parent = rig
    mesh.modifiers.new("a", "ARMATURE").object = rig
    rig.animation_data_create()
    for bone in rig.pose.bones:
        bone.rotation_mode = "XYZ"


def add_clip(rig, name: str, frames: int, fn: Callable[[float], None], step: int = 3) -> None:
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    rig.animation_data.action = action
    pose = rig.pose.bones
    for frame in list(range(0, frames, step)) + [frames]:
        for bone in pose:
            bone.rotation_euler = (0.0, 0.0, 0.0)
            bone.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
            bone.location = (0.0, 0.0, 0.0)
        fn(frame / frames if frames else 0.0)
        for bone in pose:
            bone.keyframe_insert(
                "rotation_quaternion" if bone.rotation_mode == "QUATERNION" else "rotation_euler", frame=frame
            )
            bone.keyframe_insert("location", frame=frame)
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, action)
    rig.animation_data.action = None


def unmute_nla(rig) -> None:
    for track in rig.animation_data.nla_tracks:
        track.mute = False


def triangle_count(mesh) -> int:
    return sum(len(poly.vertices) - 2 for poly in mesh.data.polygons)


def export_glb(path: str) -> None:
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", export_animation_mode="NLA_TRACKS"
    )


def sine(t: float) -> float:
    return math.sin(2.0 * math.pi * t)


def solid(name: str, verts, faces, bone: str, mat, parts: list):
    """A faceted mesh from explicit vertices, for pointed blades and flames."""
    import bmesh

    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(mat)
    group = obj.vertex_groups.new(name=bone)
    group.add(range(len(data.vertices)), 1, "REPLACE")
    parts.append(obj)
    return obj


def spindle(name: str, start, end, rings, sides: int, bone: str, mat, parts: list, flat: float = 1.0):
    """A faceted solid along start->end. rings: (t, radius); radius 0 closes to a point."""
    from mathutils import Vector

    a, b = Vector(start), Vector(end)
    axis = (b - a).normalized()
    ref = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((0, 1, 0))
    u = axis.cross(ref).normalized()
    v = u.cross(axis).normalized()
    verts, faces, loops = [], [], []
    for t, r in rings:
        c = a.lerp(b, t)
        if r <= 0.0:
            loops.append([len(verts)])
            verts.append(tuple(c))
            continue
        loop = []
        for i in range(sides):
            ang = i * math.tau / sides
            loop.append(len(verts))
            verts.append(tuple(c + u * (math.cos(ang) * r) + v * (math.sin(ang) * r * flat)))
        loops.append(loop)
    for lo, hi in zip(loops, loops[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            if len(lo) == 1:
                faces.append((lo[0], hi[i], hi[j]))
            elif len(hi) == 1:
                faces.append((lo[i], lo[j], hi[0]))
            else:
                faces.append((lo[i], lo[j], hi[j], hi[i]))
    if len(loops[0]) > 1:
        faces.append(tuple(loops[0]))
    if len(loops[-1]) > 1:
        faces.append(tuple(loops[-1]))
    return solid(name, verts, faces, bone, mat, parts)


# Every upright bone shares one frame, so poses can be written in model axes:
# -Y is forward, +Z is up, +X is the side that holds the spear.
def upright_bone(arm, name: str, head, parent: str | None = None) -> None:
    add_bone(arm, name, head, (head[0], head[1], head[2] + 0.2), parent)
    arm.edit_bones[name].roll = 0.0


def _frame():
    from mathutils import Matrix

    return Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def turn(bone, rot) -> None:
    """Set a bone's rotation from a 3x3 matrix in model axes."""
    c = _frame()
    bone.rotation_mode = "QUATERNION"
    bone.rotation_quaternion = (c.transposed() @ rot @ c).to_quaternion()


def shift(bone, offset) -> None:
    from mathutils import Vector

    bone.location = _frame().transposed() @ Vector(offset)
