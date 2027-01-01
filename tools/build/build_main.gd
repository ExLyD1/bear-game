extends SceneTree
## Builds scenes/main.tscn. Camp stage 1, hunter, floating joystick.
##   godot --headless --path . -s tools/build/build_main.gd


func _init() -> void:
	await process_frame
	var lib: GDScript = load("res://tools/build/builder_lib.gd") as GDScript
	var main := Node3D.new()
	main.name = "Main"

	_add_ground(main)
	_add_camp_earth(main)
	_add_fence(main)
	_add_border(main)
	_add_lights(main)
	_add_player(main)
	_add_snow(main)
	_add_bears(main)
	_add_meat(main)
	_add_carry(main)
	_add_fire(main)
	_add_deposit(main)
	_add_feedback(main)
	_add_hud(main)

	lib.save_scene(main, "res://scenes/main.tscn")
	main.free()
	quit()


func _add_ground(main: Node3D) -> void:
	var size: float = float(Config.MAP["ground_size"])
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0))
	main.add_child(floor_body)

	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(size, 1, size)
	var floor_collision := CollisionShape3D.new()
	floor_collision.name = "CollisionShape3D"
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#b9cfe0")
	floor_mat.roughness = 0.92
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(size, 1, size)
	floor_mesh.material = floor_mat
	var floor_mesh_instance := MeshInstance3D.new()
	floor_mesh_instance.name = "MeshInstance3D"
	floor_mesh_instance.mesh = floor_mesh
	floor_body.add_child(floor_mesh_instance)


func _add_camp_earth(main: Node3D) -> void:
	var min_x: float = float(Config.MAP["camp_min_x"])
	var max_x: float = float(Config.MAP["camp_max_x"])
	var min_z: float = float(Config.MAP["camp_min_z"])
	var max_z: float = float(Config.MAP["camp_max_z"])
	var earth := MeshInstance3D.new()
	earth.name = "CampEarth"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(max_x - min_x - 0.4, 0.04, max_z - min_z - 0.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#9a7a5c")
	mat.roughness = 0.95
	mesh.material = mat
	earth.mesh = mesh
	earth.position = Vector3((min_x + max_x) * 0.5, 0.02, (min_z + max_z) * 0.5)
	main.add_child(earth)


func _add_fence(main: Node3D) -> void:
	var fence := Node3D.new()
	fence.name = "Fence"
	main.add_child(fence)
	var min_x: float = float(Config.MAP["camp_min_x"])
	var max_x: float = float(Config.MAP["camp_max_x"])
	var min_z: float = float(Config.MAP["camp_min_z"])
	var max_z: float = float(Config.MAP["camp_max_z"])
	var spacing: float = float(Config.MAP["fence_post_spacing"])
	var gate_half: float = float(Config.MAP["gate_width"]) * 0.5

	var posts: Array[Vector3] = []
	var x: float = min_x
	while x <= max_x + 0.01:
		if absf(x) > gate_half:
			posts.append(Vector3(x, 0, min_z))
		posts.append(Vector3(x, 0, max_z))
		x += spacing
	var z: float = min_z + spacing
	while z < max_z - 0.01:
		posts.append(Vector3(min_x, 0, z))
		posts.append(Vector3(max_x, 0, z))
		z += spacing

	var i: int = 0
	for pos: Vector3 in posts:
		_add_post(fence, "Post_%d" % i, pos)
		i += 1

	# Rails along each side, skipping the north gate.
	_add_rail(fence, "RailSouth", Vector3(0, 0.7, max_z), Vector3(max_x - min_x, 0.12, 0.12))
	_add_rail(fence, "RailWest", Vector3(min_x, 0.7, (min_z + max_z) * 0.5), Vector3(0.12, 0.12, max_z - min_z))
	_add_rail(fence, "RailEast", Vector3(max_x, 0.7, (min_z + max_z) * 0.5), Vector3(0.12, 0.12, max_z - min_z))
	var north_len: float = (max_x - min_x - float(Config.MAP["gate_width"])) * 0.5
	_add_rail(fence, "RailNorthL", Vector3(min_x + north_len * 0.5, 0.7, min_z), Vector3(north_len, 0.12, 0.12))
	_add_rail(fence, "RailNorthR", Vector3(max_x - north_len * 0.5, 0.7, min_z), Vector3(north_len, 0.12, 0.12))
	_add_rail_body(fence, "BlockSouth", Vector3(0, 0.55, max_z), Vector3(max_x - min_x, 1.1, 0.28))
	_add_rail_body(fence, "BlockWest", Vector3(min_x, 0.55, (min_z + max_z) * 0.5), Vector3(0.28, 1.1, max_z - min_z))
	_add_rail_body(fence, "BlockEast", Vector3(max_x, 0.55, (min_z + max_z) * 0.5), Vector3(0.28, 1.1, max_z - min_z))
	_add_rail_body(fence, "BlockNorthL", Vector3(min_x + north_len * 0.5, 0.55, min_z), Vector3(north_len, 1.1, 0.28))
	_add_rail_body(fence, "BlockNorthR", Vector3(max_x - north_len * 0.5, 0.55, min_z), Vector3(north_len, 1.1, 0.28))

	var gate := Node3D.new()
	gate.name = "Gate"
	gate.position = Vector3(0, 0, min_z)
	main.add_child(gate)
	_add_post(gate, "GateL", Vector3(-gate_half, 0, 0))
	_add_post(gate, "GateR", Vector3(gate_half, 0, 0))


func _add_post(parent: Node, post_name: String, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = post_name
	body.position = pos
	parent.add_child(body)
	var height: float = float(Config.MAP["fence_height"])
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.09
	mesh.bottom_radius = 0.11
	mesh.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#8a5a34")
	mat.roughness = 0.9
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.position = Vector3(0, height * 0.5, 0)
	body.add_child(mi)
	var cap := MeshInstance3D.new()
	cap.name = "Snow"
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.12
	cap_mesh.height = 0.16
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color("#e3edf4")
	cap_mesh.material = snow
	cap.mesh = cap_mesh
	cap.position = Vector3(0, height + 0.02, 0)
	body.add_child(cap)
	var shape := CylinderShape3D.new()
	shape.radius = 0.12
	shape.height = height
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	col.position = Vector3(0, height * 0.5, 0)
	body.add_child(col)


func _add_rail_body(parent: Node, body_name: String, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = pos
	parent.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	body.add_child(col)


func _add_rail(parent: Node, rail_name: String, pos: Vector3, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = rail_name
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#8a5a34")
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)


func _add_border(main: Node3D) -> void:
	var border := Node3D.new()
	border.name = "Border"
	main.add_child(border)

	# Invisible walls so the player cannot leave, and hills so the edge is never seen.
	# Keep the camera, which sits behind the player, over the floor at every wall.
	var half: float = float(Config.MAP["ground_size"]) * 0.5 - float(Config.MAP["wall_inset"])
	_add_wall(border, "WallN", Vector3(0, 2, -half), Vector3(half * 2.0, 4, 1))
	_add_wall(border, "WallS", Vector3(0, 2, half), Vector3(half * 2.0, 4, 1))
	_add_wall(border, "WallW", Vector3(-half, 2, 0), Vector3(1, 4, half * 2.0))
	_add_wall(border, "WallE", Vector3(half, 2, 0), Vector3(1, 4, half * 2.0))

	# The treeline closes the play area.
	var edge: float = float(Config.MAP["clearing_half_x"])
	var north: float = float(Config.MAP["field_a_min_z"]) - float(Config.MAP["clearing_north"])
	var south: float = float(Config.MAP["camp_min_z"])
	var mid_z: float = (north + south) * 0.5
	_add_wall(border, "EdgeN", Vector3(0, 2, north - 0.5), Vector3(edge * 2.0 + 2.0, 4, 1))
	# Low snow banks beside the camp keep the hunter north of the fence line.
	var bank_len: float = edge - float(Config.MAP["camp_max_x"])
	for side: float in [-1.0, 1.0]:
		var bank_x: float = side * (edge - bank_len * 0.5)
		_add_wall(border, "EdgeS%s" % ("W" if side < 0.0 else "E"), Vector3(bank_x, 2, south + 0.5), Vector3(bank_len, 4, 1))
		var bank := MeshInstance3D.new()
		bank.name = "Bank%s" % ("W" if side < 0.0 else "E")
		var mound := SphereMesh.new()
		mound.radius = 1.0
		mound.height = 1.0
		mound.radial_segments = 10
		mound.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#d3e1ec")
		mat.roughness = 0.95
		mound.material = mat
		bank.mesh = mound
		bank.transform = Transform3D(Basis.from_scale(Vector3(bank_len * 0.5 + 1.2, 1.3, 1.1)), Vector3(bank_x + side * 1.0, 0, south + 0.9))
		border.add_child(bank)
	_add_wall(border, "EdgeW", Vector3(-edge - 0.5, 2, mid_z), Vector3(1, 4, south - north + 2.0))
	_add_wall(border, "EdgeE", Vector3(edge + 0.5, 2, mid_z), Vector3(1, 4, south - north + 2.0))

	_add_multimesh_pines(border)
	_add_multimesh_rocks(border)
	_add_hills(border)
	_add_ground_detail(border)


## Flat snow drifts, pebbles and a trodden path. Nothing here blocks movement.
func _add_ground_detail(parent: Node) -> void:
	var lib: GDScript = load("res://tools/build/builder_lib.gd") as GDScript
	var rng := RandomNumberGenerator.new()
	rng.seed = 1303
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 1.0
	disc.radial_segments = 9
	disc.rings = 1
	var mound := SphereMesh.new()
	mound.radius = 1.0
	mound.height = 1.0
	mound.radial_segments = 6
	mound.rings = 2
	var light: Array[Transform3D] = []
	var shade: Array[Transform3D] = []
	var pebbles: Array[Transform3D] = []
	var tufts: Array[Transform3D] = []
	var path: Array[Transform3D] = []
	var north: float = float(Config.MAP["field_a_min_z"]) - 8.0
	var gate: float = float(Config.MAP["camp_min_z"])
	var south: float = float(Config.MAP["field_a_max_z"])
	for i: int in int(Config.MAP["drift_count"]):
		var at := Vector3(rng.randf_range(-18.0, 18.0), 0.0, rng.randf_range(north, 16.0))
		if _in_camp(at, 3.0):
			continue
		var r: float = rng.randf_range(0.7, 2.0)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)) * Basis.from_scale(Vector3(r * 1.8, 0.01, r * 0.8)), at)
		if i % 2 == 0:
			xf.origin.y = 0.012
			light.append(xf)
		else:
			xf.origin.y = 0.006
			shade.append(xf)
	for i: int in int(Config.MAP["pebble_count"]):
		var at := Vector3(rng.randf_range(-13.0, 13.0), 0.0, rng.randf_range(north + 4.0, 12.0))
		if _in_camp(at, 0.8) or (absf(at.x) < 2.0 and at.z > south):
			continue
		var r: float = rng.randf_range(0.12, 0.26)
		if i % 3 == 0:
			pebbles.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r * 1.3, r * 1.2, r)), at))
			continue
		for k: int in 3:
			var off := Vector3(float(k - 1) * 0.13, 0.12, rng.randf_range(-0.08, 0.08))
			var tilt := Basis(Vector3.BACK, float(1 - k) * 0.4) * Basis.from_scale(Vector3(0.06, 0.3 + 0.1 * float(k % 2), 0.06))
			tufts.append(Transform3D(tilt, at + off))
	var z: float = gate
	while z > south - 1.5:
		var w: float = 1.0 * clampf((z - south + 2.0) / 4.0, 0.3, 1.0)
		path.append(Transform3D(Basis.from_scale(Vector3(w, 0.01, 0.9)), Vector3(sin((z - gate) * 0.45) * 0.5, 0.02, z)))
		z -= 0.35
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 1.0
	blade.height = 1.0
	blade.radial_segments = 4
	blade.rings = 1
	_add_mm(parent, "SnowDrifts", disc, Color("#c2d6e5"), light, lib, false)
	_add_mm(parent, "SnowPatches", disc, Color("#afc6d9"), shade, lib, false)
	_add_mm(parent, "Path", disc, Color("#bcc4cf"), path, lib, false)
	_add_mm(parent, "Pebbles", mound, Color("#8a939c"), pebbles, lib, false)
	_add_mm(parent, "Tufts", blade, Color("#7f9a86"), tufts, lib, false)


func _in_camp(at: Vector3, margin: float) -> bool:
	return at.x > float(Config.MAP["camp_min_x"]) - margin and at.x < float(Config.MAP["camp_max_x"]) + margin \
		and at.z > float(Config.MAP["camp_min_z"]) - margin and at.z < float(Config.MAP["camp_max_z"]) + margin


func _add_wall(parent: Node, wall_name: String, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = wall_name
	body.position = pos
	parent.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)


func _pine_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var inner: float = float(Config.MAP["border_inner"])
	var outer: float = float(Config.MAP["border_outer"])
	# Two rings so the forest wraps the world instead of sitting in one hedge.
	for ring: int in 2:
		var radius: float = inner + float(ring) * 7.5
		var count: int = 28 + ring * 8
		for i: int in count:
			var ang: float = float(i) / float(count) * TAU + float(ring) * 0.11
			var jitter: float = float((i * 3 + ring) % 5) * 0.35
			var pos := Vector3(cos(ang) * (radius + jitter), 0.0, sin(ang) * (radius + jitter) - 7.0)
			if _pine_blocked(pos):
				continue
			spots.append(pos)
	var extra: int = int(Config.MAP["pine_count"])
	for i: int in extra:
		var ang: float = float(i) * 2.399963
		var t: float = float(i % 5) / 4.0
		var radius: float = inner + 2.0 + t * (outer - inner - 2.0)
		var pos := Vector3(cos(ang) * radius, 0.0, sin(ang) * radius - 6.0)
		if _pine_blocked(pos):
			continue
		spots.append(pos)
	# A loose treeline frames the clearing on both sides and behind the field.
	var edge: float = float(Config.MAP["clearing_half_x"]) + 3.2
	var north: float = float(Config.MAP["field_a_min_z"]) - float(Config.MAP["clearing_north"]) - 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1404
	var z: float = float(Config.MAP["camp_min_z"]) - 1.5
	while z > north:
		for side: float in [-1.0, 1.0]:
			spots.append(Vector3(side * (edge + rng.randf_range(0.0, 2.0)), 0.0, z + rng.randf_range(-1.0, 1.0)))
		z -= 3.4
	for row: int in 2:
		var x: float = -edge - 2.0 + float(row) * 1.5
		while x <= edge + 2.0:
			spots.append(Vector3(x + rng.randf_range(-0.8, 0.8), 0.0, north - float(row) * 4.0 - rng.randf_range(0.0, 2.0)))
			x += rng.randf_range(3.6, 5.2)
	return spots


func _pine_blocked(pos: Vector3) -> bool:
	# SPEC 7: nothing between the camera and the camp. The camera sits on +Z,
	# so the whole southern wedge stays clear, not only the centre corridor.
	if pos.z > 6.0:
		return true
	# Keep the north field and the gate approach open for bears.
	var field_north: float = float(Config.MAP["field_a_min_z"]) - float(Config.MAP["clearing_north"])
	if pos.z > field_north and absf(pos.x) < float(Config.MAP["clearing_half_x"]):
		return true
	# A trunk just outside the wall still hides a hunter pressed against it.
	var margin: float = float(Config.MAP["tree_margin"])
	var south: float = float(Config.MAP["camp_min_z"])
	if pos.z > field_north - margin and pos.z < south + margin and absf(pos.x) < float(Config.MAP["clearing_half_x"]) + margin:
		return true
	return false


func _add_multimesh_pines(parent: Node) -> void:
	var lib: GDScript = load("res://tools/build/builder_lib.gd") as GDScript
	var spots: Array[Vector3] = _pine_spots()
	var trunk_xforms: Array[Transform3D] = []
	var leaf_xforms: Array[Transform3D] = []
	var crown_xforms: Array[Transform3D] = []
	var snow_xforms: Array[Transform3D] = []
	for i: int in spots.size():
		var pos: Vector3 = spots[i]
		var variant: int = i % 3
		var height: float = 4.2 + float(variant) * 1.15 + float(i % 2) * 0.35
		var width: float = 1.25 + float(variant) * 0.28
		var yaw: float = float(i) * 0.7
		var basis := Basis(Vector3.UP, yaw)
		trunk_xforms.append(Transform3D(basis.scaled(Vector3(1.15, height * 0.32, 1.15)), pos + Vector3(0, height * 0.16, 0)))
		leaf_xforms.append(Transform3D(basis.scaled(Vector3(width, height * 0.48, width)), pos + Vector3(0, height * 0.48, 0)))
		crown_xforms.append(Transform3D(basis.scaled(Vector3(width * 0.72, height * 0.38, width * 0.72)), pos + Vector3(0, height * 0.74, 0)))
		snow_xforms.append(Transform3D(basis.scaled(Vector3(width * 0.42, height * 0.16, width * 0.42)), pos + Vector3(0, height * 0.96, 0)))

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.18
	trunk.height = 1.0
	trunk.radial_segments = 5
	_add_mm(parent, "PineTrunks", trunk, Color("#6b4428"), trunk_xforms, lib)

	var leaf := CylinderMesh.new()
	leaf.top_radius = 0.04
	leaf.bottom_radius = 1.0
	leaf.height = 1.0
	leaf.radial_segments = 6
	_add_mm(parent, "Pines", leaf, Color("#2f5d52"), leaf_xforms, lib)
	_add_mm(parent, "PineCrowns", leaf, Color("#3f6f63"), crown_xforms, lib)

	var cap := CylinderMesh.new()
	cap.top_radius = 0.02
	cap.bottom_radius = 0.7
	cap.height = 1.0
	cap.radial_segments = 6
	_add_mm(parent, "PineSnow", cap, Color("#e3edf4"), snow_xforms, lib)


func _add_mm(parent: Node, node_name: String, mesh: Mesh, color: Color, xforms: Array[Transform3D], lib: GDScript, shadow: bool = true) -> void:
	var mm := MultiMesh.new()
	mm.mesh = mesh
	lib.fill_multimesh(mm, xforms)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	inst.material_override = mat
	if not shadow:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)


func _add_multimesh_rocks(parent: Node) -> void:
	var lib: GDScript = load("res://tools/build/builder_lib.gd") as GDScript
	var rock := SphereMesh.new()
	rock.radius = 1.15
	rock.height = 1.45
	rock.radial_segments = 6
	rock.rings = 3
	var snow := SphereMesh.new()
	snow.radius = 0.55
	snow.height = 0.35
	snow.radial_segments = 6
	snow.rings = 2
	var spots: Array[Vector3] = [
		Vector3(-14.5, 0.0, -11.0), Vector3(15.2, 0.0, -10.4), Vector3(-17.5, 0.0, 1.5),
		Vector3(17.0, 0.0, 3.2), Vector3(-13.0, 0.0, -20.5), Vector3(12.4, 0.0, -21.8),
		Vector3(-20.5, 0.0, -7.0), Vector3(20.2, 0.0, -5.5), Vector3(-16.0, 0.0, 8.5),
		Vector3(16.5, 0.0, 9.0), Vector3(-22.0, 0.0, -16.0), Vector3(22.5, 0.0, -14.0),
		Vector3(-11.5, 0.0, -24.0), Vector3(10.8, 0.0, -25.5), Vector3(-19.0, 0.0, 14.0),
		Vector3(19.5, 0.0, 13.5), Vector3(-24.0, 0.0, 2.0), Vector3(24.0, 0.0, -1.0),
	]
	var rock_x: Array[Transform3D] = []
	var snow_x: Array[Transform3D] = []
	for i: int in spots.size():
		var s: float = 1.15 + float(i % 4) * 0.28
		var reach: float = rock.radius * s * 1.35
		spots[i].x = signf(spots[i].x) * maxf(absf(spots[i].x), float(Config.MAP["clearing_half_x"]) + 2.5 + reach)
		var basis := Basis.IDENTITY.scaled(Vector3(s * 1.35, s * 0.75, s))
		rock_x.append(Transform3D(basis, spots[i] + Vector3(0, 0.38 * s, 0)))
		snow_x.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s * 0.9, s * 0.7, s * 0.9)), spots[i] + Vector3(0, 0.85 * s, 0)))
	_add_mm(parent, "Rocks", rock, Color("#7d868f"), rock_x, lib)
	_add_mm(parent, "RockSnow", snow, Color("#e3edf4"), snow_x, lib)


func _add_hills(parent: Node) -> void:
	var hills := Node3D.new()
	hills.name = "Hills"
	parent.add_child(hills)
	var ring: float = float(Config.MAP["hill_radius"])
	var i: int = 0
	for k: int in 16:
		var ang: float = float(k) / 16.0 * TAU
		var pos := Vector3(cos(ang) * ring, -2.8, sin(ang) * ring - 4.0)
		var mi := MeshInstance3D.new()
		mi.name = "Hill_%d" % i
		var mesh := SphereMesh.new()
		mesh.radius = 13.5 + float(k % 3) * 1.8
		mesh.height = 12.0 + float(k % 2) * 2.4
		mesh.radial_segments = 8
		mesh.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#9eb4c6")
		mat.roughness = 0.95
		mesh.material = mat
		mi.mesh = mesh
		mi.position = pos
		hills.add_child(mi)
		i += 1


func _add_lights(main: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "DirectionalLight3D"
	sun.shadow_enabled = true
	sun.light_energy = 0.70
	sun.light_color = Color("#fff1dc")
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.directional_shadow_max_distance = 35.0
	main.add_child(sun)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#a9c8e0")
	sky_mat.sky_horizon_color = Color("#c5d8ea")
	sky_mat.ground_bottom_color = Color("#b9cfe0")
	sky_mat.ground_horizon_color = Color("#c5d8ea")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9c8f0")
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color("#c5d8ea")
	env.fog_density = float(Config.MAP["fog_density"])
	env.fog_aerial_perspective = 0.35
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = env
	main.add_child(world)


func _add_fire(main: Node3D) -> void:
	var fire := Node3D.new()
	fire.name = "Fire1"
	fire.set_script(load("res://src/systems/fire.gd"))
	var spot: Vector3 = Config.MAP["fire_1"]
	fire.transform = Transform3D(Basis.IDENTITY, spot)
	var packed: PackedScene = load("res://assets/models/fire.glb") as PackedScene
	if packed != null:
		var model: Node = packed.instantiate()
		model.name = "Model"
		fire.add_child(model)
	var body := StaticBody3D.new()
	body.name = "Block"
	var shape := CylinderShape3D.new()
	shape.radius = 0.7
	shape.height = 1.0
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	col.position.y = 0.5
	body.add_child(col)
	fire.add_child(body)
	main.add_child(fire)


func _add_deposit(main: Node3D) -> void:
	var zone := Node3D.new()
	zone.name = "Deposit"
	zone.set_script(load("res://src/systems/deposit.gd"))
	zone.set("player_path", NodePath("../Player"))
	zone.set("carry_path", NodePath("../Carry"))
	zone.set("fire_path", NodePath("../Fire1"))
	main.add_child(zone)

	var mark := MeshInstance3D.new()
	mark.name = "DropMark"
	var mesh := TorusMesh.new()
	mesh.outer_radius = float(Config.MAP["drop_radius"])
	mesh.inner_radius = mesh.outer_radius - 0.16
	mesh.rings = 32
	mesh.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#f2e6c8")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	mark.mesh = mesh
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spot: Vector3 = Config.MAP["drop_zone"]
	mark.transform = Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), Vector3(spot.x, 0.05, spot.z))
	zone.add_child(mark)


func _add_feedback(main: Node3D) -> void:
	var fx := Node3D.new()
	fx.name = "Feedback"
	fx.set_script(load("res://src/ui/feedback.gd"))
	fx.set("player_path", NodePath("../Player"))
	main.add_child(fx)


func _add_carry(main: Node3D) -> void:
	var carry := Node3D.new()
	carry.name = "Carry"
	carry.set_script(load("res://src/systems/carry.gd"))
	carry.set("player_path", NodePath("../Player"))
	carry.set("pool_path", NodePath("../MeatPool"))
	main.add_child(carry)


func _add_meat(main: Node3D) -> void:
	var pool := Node3D.new()
	pool.name = "MeatPool"
	pool.set_script(load("res://src/systems/meat_pool.gd"))
	main.add_child(pool)


func _add_bears(main: Node3D) -> void:
	var field := Node3D.new()
	field.name = "BearField"
	field.set_script(load("res://src/systems/bear_field.gd"))
	field.set("player_path", NodePath("../Player"))
	main.add_child(field)


func _add_snow(main: Node3D) -> void:
	var snow := Node3D.new()
	snow.name = "Snow"
	snow.set_script(load("res://src/ui/snow_fx.gd"))
	main.add_child(snow)


func _add_player(main: Node3D) -> void:
	var player_scene: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	if player_scene == null:
		push_error("build_main.gd: player.tscn is missing. Run build_player.gd first.")
		quit(1)
		return
	var player: Node = player_scene.instantiate()
	player.name = "Player"
	var start: Vector3 = Config.MAP["player_start"]
	# North is -Z. The hunter mesh faces +Z at yaw 0, so yaw PI faces the gate.
	player.transform = Transform3D(Basis(Vector3.UP, PI), start)
	main.add_child(player)
	var combat: Node = player.get_node_or_null("Combat")
	if combat != null:
		combat.set("field_path", NodePath("../../BearField"))


func _add_hud(main: Node3D) -> void:
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	main.add_child(hud)

	var stick := VirtualJoystick.new()
	stick.name = "Joystick"
	stick.anchor_left = 0.0
	stick.anchor_right = 1.0
	stick.anchor_top = float(Config.UI["joystick_zone_top"])
	stick.anchor_bottom = 1.0
	stick.joystick_mode = VirtualJoystick.JOYSTICK_DYNAMIC
	stick.visibility_mode = VirtualJoystick.VISIBILITY_WHEN_TOUCHED
	stick.joystick_size = float(Config.UI["joystick_base_px"])
	stick.tip_size = float(Config.UI["joystick_knob_px"])
	stick.deadzone_ratio = 0.0
	stick.clampzone_ratio = float(Config.UI["joystick_full_throw"])
	stick.action_left = "move_left"
	stick.action_right = "move_right"
	stick.action_up = "move_up"
	stick.action_down = "move_down"
	stick.modulate = Color(1, 1, 1, float(Config.UI["joystick_opacity"]))
	hud.add_child(stick)
