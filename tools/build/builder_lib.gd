extends RefCounted
## Shared helpers for scene builders. Godot writes the .tscn; we never edit it by hand.
## SPEC.md 4.2: set owner on every descendant, stop at instanced scenes.


static func own_tree(root: Node, node: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root
		# Instanced scenes keep their internal owners. Only the instance is owned here.
		if child.scene_file_path != "":
			continue
		own_tree(root, child)


static func save_scene(root: Node, path: String) -> void:
	own_tree(root, root)
	var packed: PackedScene = PackedScene.new()
	var pack_err: int = packed.pack(root)
	if pack_err != OK:
		push_error("PackedScene.pack failed for %s: %s" % [path, pack_err])
		return
	var save_err: int = ResourceSaver.save(packed, path)
	if save_err != OK:
		push_error("ResourceSaver.save failed for %s: %s" % [path, save_err])
		return
	print("wrote ", path)


static func ensure_dir(path: String) -> void:
	var abs_dir: String = ProjectSettings.globalize_path(path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(abs_dir)


## Headless Godot 4.7 never allocates a MultiMesh buffer, so set_instance_transform
## writes nothing. Fill the 3x4 float buffer by hand so builders can stay headless.
static func fill_multimesh(mm: MultiMesh, xforms: Array[Transform3D]) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = xforms.size()
	var buf := PackedFloat32Array()
	buf.resize(xforms.size() * 12)
	for i: int in xforms.size():
		var t: Transform3D = xforms[i]
		var o: int = i * 12
		buf[o + 0] = t.basis.x.x
		buf[o + 1] = t.basis.y.x
		buf[o + 2] = t.basis.z.x
		buf[o + 3] = t.origin.x
		buf[o + 4] = t.basis.x.y
		buf[o + 5] = t.basis.y.y
		buf[o + 6] = t.basis.z.y
		buf[o + 7] = t.origin.y
		buf[o + 8] = t.basis.x.z
		buf[o + 9] = t.basis.y.z
		buf[o + 10] = t.basis.z.z
		buf[o + 11] = t.origin.z
	mm.buffer = buf
