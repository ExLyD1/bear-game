extends SceneTree
## Builds scenes/main.tscn. Run after build_player.gd:
##   godot --headless --path . -s tools/build/build_main.gd


func _init() -> void:
	await process_frame
	var lib: GDScript = load("res://tools/build/builder_lib.gd") as GDScript
	var main := Node3D.new()
	main.name = "Main"

	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0))
	main.add_child(floor_body)

	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(100, 1, 100)
	var floor_collision := CollisionShape3D.new()
	floor_collision.name = "CollisionShape3D"
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.725, 0.812, 0.878, 1)  # #b9cfe0 snow, SPEC 4.4
	floor_mat.roughness = 0.9
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(100, 1, 100)
	floor_mesh.material = floor_mat
	var floor_mesh_instance := MeshInstance3D.new()
	floor_mesh_instance.name = "MeshInstance3D"
	floor_mesh_instance.mesh = floor_mesh
	floor_body.add_child(floor_mesh_instance)

	var sun := DirectionalLight3D.new()
	sun.name = "DirectionalLight3D"
	sun.shadow_enabled = true
	sun.light_energy = 0.70
	sun.light_color = Color("#fff1dc")
	sun.rotation_degrees = Vector3(-50, -35, 0)
	main.add_child(sun)

	var sky_mat := ProceduralSkyMaterial.new()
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

	var player_scene: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	if player_scene == null:
		push_error("build_main.gd: player.tscn is missing. Run build_player.gd first.")
		quit(1)
		return
	var player: Node = player_scene.instantiate()
	player.name = "Player"
	player.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0))
	main.add_child(player)

	var hud := CanvasLayer.new()
	hud.name = "HUD"
	main.add_child(hud)

	var stick := VirtualJoystick.new()
	stick.name = "Joystick"
	stick.anchor_left = 0.0
	stick.anchor_right = 1.0
	stick.anchor_top = float(Config.UI["joystick_zone_top"])
	stick.anchor_bottom = 1.0
	stick.offset_left = 0.0
	stick.offset_top = 0.0
	stick.offset_right = 0.0
	stick.offset_bottom = 0.0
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

	lib.save_scene(main, "res://scenes/main.tscn")
	main.free()
	quit()
