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
