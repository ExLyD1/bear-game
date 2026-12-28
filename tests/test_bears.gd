extends GdUnitTestSuite
## F2.2: field A holds a pool of wandering polar bears.


func test_field_a_spawns_six_bears_inside_the_field() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var field: Node = main.get_node("BearField")
	assert_int(field.living_count()).is_equal(int(Config.BEARS["field_a_count"]))
	assert_int(field.bears.size()).is_equal(6)
	for bear: Node3D in field.bears:
		assert_float(bear.global_position.x).is_between(float(Config.MAP["field_a_min_x"]), float(Config.MAP["field_a_max_x"]))
		assert_float(bear.global_position.z).is_between(float(Config.MAP["field_a_min_z"]), float(Config.MAP["field_a_max_z"]))
		assert_int(bear.hp).is_equal(3)


func test_bears_stay_inside_the_field_while_wandering() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var field: Node = main.get_node("BearField")
	for _step: int in 40:
		for bear: Node3D in field.bears:
			bear._process(0.2)
	for bear: Node3D in field.bears:
		assert_float(bear.global_position.x).is_between(float(Config.MAP["field_a_min_x"]) - 0.01, float(Config.MAP["field_a_max_x"]) + 0.01)
		assert_float(bear.global_position.z).is_between(float(Config.MAP["field_a_min_z"]) - 0.01, float(Config.MAP["field_a_max_z"]) + 0.01)
	assert_int(field.living_count()).is_equal(6)
