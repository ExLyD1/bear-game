extends GdUnitTestSuite
## F1.6: pooled footprints, puffs and falling snow.


func test_snow_pools_stay_under_the_flake_budget() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var snow: Node = main.get_node("Snow")
	var flakes: MultiMeshInstance3D = snow.get_node("Flakes") as MultiMeshInstance3D
	var prints: MultiMeshInstance3D = snow.get_node("Footprints") as MultiMeshInstance3D
	assert_int(flakes.multimesh.instance_count).is_equal(int(Config.SNOW["flake_count"]))
	assert_int(flakes.multimesh.instance_count).is_less(120)
	assert_int(prints.multimesh.instance_count).is_equal(int(Config.SNOW["footprint_count"]))
	assert_object(snow.get_node_or_null("Puffs")).is_not_null()
	var print_mesh: BoxMesh = prints.multimesh.mesh as BoxMesh
	assert_object(print_mesh).is_not_null()
	assert_float(print_mesh.size.x).is_equal_approx(float(Config.SNOW["footprint_width"]), 0.001)
	assert_float(print_mesh.size.z).is_equal_approx(float(Config.SNOW["footprint_length"]), 0.001)


func test_running_lays_footprints_from_the_pool() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var snow: Node = main.get_node("Snow")
	var player: CharacterBody3D = main.get_node("Player") as CharacterBody3D
	player.velocity = Vector3(0.0, 0.0, -4.5)
	for _i: int in 12:
		player.global_position += Vector3(0.0, 0.0, -0.5)
		snow._process(0.1)
	assert_int(snow.prints_laid).is_greater(3)
	assert_int(snow.prints_laid).is_less_equal(int(Config.SNOW["footprint_count"]) + 12)
