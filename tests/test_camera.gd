extends GdUnitTestSuite
## F1.5: fixed camera, FOV 55, stack zoom and arena zoom.


func _camera() -> Camera3D:
	var packed: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	var player: Node = packed.instantiate()
	add_child(player)
	auto_free(player)
	var camera: Camera3D = player.get_node("CameraRig") as Camera3D
	return camera


func test_fov_keeps_width_on_tall_phones() -> void:
	var camera: Camera3D = _camera()
	assert_float(camera.fov).is_equal_approx(float(Config.CAMERA["fov"]), 0.01)
	assert_int(camera.keep_aspect).is_equal(Camera3D.KEEP_WIDTH)
	# Horizontal 55 degrees at the current rig distance is about 11.5 m of ground.
	var distance: float = Vector3(0.0, float(Config.CAMERA["height"]), float(Config.CAMERA["distance_behind"])).length()
	var width: float = 2.0 * distance * tan(deg_to_rad(camera.fov * 0.5))
	assert_float(width).is_between(10.5, 12.5)


func test_stack_and_arena_zoom_scale_the_offset() -> void:
	var camera: Camera3D = _camera()
	camera.stack_ratio = 1.0
	camera.in_arena = false
	var stack_scale: float = 1.0 + float(Config.CAMERA["stack_zoom"])
	assert_float(stack_scale).is_equal_approx(1.55, 0.001)
	camera.in_arena = true
	assert_float(float(Config.CAMERA["arena_zoom"])).is_equal_approx(1.30, 0.001)
	# One process step must start moving the rig outward from the base offset.
	camera._placed = false
	camera._process(0.5)
	var zoom: float = float(Config.CAMERA["arena_zoom"])
	var expected := Vector3(
		0.0,
		float(Config.CAMERA["look_height"]) + float(Config.CAMERA["height"]) * zoom,
		float(Config.CAMERA["distance_behind"]) * zoom
	).length()
	var after: float = camera.global_position.distance_to(camera.get_parent().global_position)
	assert_float(after).is_equal_approx(expected, 0.05)


func test_zoom_follows_the_height_of_the_tower() -> void:
	var camera: Camera3D = _camera()
	Events.stack_changed.emit(5, 5)
	assert_float(camera.stack_ratio).is_equal(0.0)
	Events.stack_changed.emit(50, 50)
	assert_float(camera.stack_ratio).is_equal(1.0)


func test_a_tall_tower_raises_the_look_point() -> void:
	var camera: Camera3D = _camera()
	camera.in_arena = false
	camera.stack_ratio = 1.0
	camera._placed = false
	camera._process(0.5)
	var look: float = float(Config.CAMERA["look_height"]) + float(Config.CAMERA["look_lift"])
	var zoom: float = 1.0 + float(Config.CAMERA["stack_zoom"])
	var expected := Vector3(
		0.0,
		look + float(Config.CAMERA["height"]) * zoom,
		float(Config.CAMERA["distance_behind"]) * zoom
	).length()
	var after: float = camera.global_position.distance_to(camera.get_parent().global_position)
	assert_float(after).is_equal_approx(expected, 0.05)
	assert_float(float(Config.CAMERA["look_lift"])).is_greater(2.0)
