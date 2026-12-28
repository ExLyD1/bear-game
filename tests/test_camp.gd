extends GdUnitTestSuite
## F1.3: camp stage 1 has ground, fence, gate and readable light.


func test_main_has_camp_stage_1_nodes() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	assert_object(main.get_node_or_null("Floor")).is_not_null()
	assert_object(main.get_node_or_null("CampEarth")).is_not_null()
	assert_object(main.get_node_or_null("Fence")).is_not_null()
	assert_object(main.get_node_or_null("Gate")).is_not_null()
	assert_object(main.get_node_or_null("Gate/GateL")).is_not_null()
	assert_object(main.get_node_or_null("Gate/GateR")).is_not_null()
	var fence: Node = main.get_node("Fence")
	assert_int(fence.get_child_count()).is_greater(8)


func test_player_starts_inside_the_north_gate() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	var player: Node3D = main.get_node("Player") as Node3D
	var start: Vector3 = Config.MAP["player_start"]
	assert_float(player.position.x).is_equal_approx(start.x, 0.01)
	assert_float(player.position.z).is_equal_approx(start.z, 0.01)


func test_sun_matches_snow_light_values() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	var sun: DirectionalLight3D = main.get_node("DirectionalLight3D") as DirectionalLight3D
	assert_float(sun.light_energy).is_equal_approx(0.70, 0.001)
	assert_bool(sun.shadow_enabled).is_true()
