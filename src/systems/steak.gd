extends RefCounted
## Code-built steak meshes. Imported glTF roots can keep drawing after hide on the
## software renderer, so pools copy the meat mesh onto a MeshInstance3D.


static var _mesh: Mesh = null


static func mesh() -> Mesh:
	if _mesh != null:
		return _mesh
	var packed: PackedScene = load("res://assets/models/meat.glb") as PackedScene
	if packed == null:
		return null
	var source: Node = packed.instantiate()
	var found: Array[Node] = source.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty() and source is MeshInstance3D:
		found.append(source)
	if found.is_empty():
		source.free()
		return null
	_mesh = (found[0] as MeshInstance3D).mesh
	source.free()
	return _mesh


static func make(node_name: String, meat_scale: float) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = node_name
	piece.mesh = mesh()
	piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
	piece.visible = false
	return piece
