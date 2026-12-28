extends GdUnitTestSuite
## F2.4: a hit flashes, squashes and pushes; death sinks the bear before it hides.


func _open() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	return main


func test_a_hit_squashes_pushes_and_flashes() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var bear: Node3D = field.bears[0]
	bear.global_position = Vector3(0.0, 0.0, -12.0)
	var before: Vector3 = bear.global_position
	bear.take_hit(1, Vector3(0.0, 0.0, -10.0))
	assert_int(bear.hp).is_equal(2)
	assert_float(bear.global_position.z).is_less(before.z)
	bear.step(0.02, field.bears)
	assert_float(bear.scale.y).is_less(0.95)
	var mesh: MeshInstance3D = _mesh(bear)
	assert_object(mesh.material_overlay).is_not_null()


func test_death_sinks_before_the_bear_hides() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var bear: Node3D = field.bears[0]
	field.kill_bear(bear)
	assert_bool(bear.alive).is_false()
	assert_bool(bear.visible).is_true()
	bear.step(0.07, field.bears)
	bear.step(0.30, field.bears)
	assert_float(bear.position.y).is_less(-0.1)
	assert_bool(bear.visible).is_true()
	bear.step(0.60, field.bears)
	assert_bool(bear.visible).is_false()
	assert_int(bear.state).is_equal(bear.State.DEAD)


func _mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = _mesh(child)
		if found != null:
			return found
	return null
