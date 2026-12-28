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
	_add_lights(main)
	_add_player(main)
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
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9c8f0")
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = env
	main.add_child(world)


func _add_player(main: Node3D) -> void:
	var player_scene: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	if player_scene == null:
		push_error("build_main.gd: player.tscn is missing. Run build_player.gd first.")
		quit(1)
		return
	var player: Node = player_scene.instantiate()
	player.name = "Player"
	var start: Vector3 = Config.MAP["player_start"]
	player.transform = Transform3D(Basis.IDENTITY, start)
	main.add_child(player)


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
