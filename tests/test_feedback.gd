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
	# The fur stays on the mesh, so the flash does not erase the bear.
	assert_object(mesh.material_override).is_null()
	bear.step(float(Config.BEARS["flash_time"]) + 0.02, field.bears)
	assert_object(mesh.material_overlay).is_null()


func test_death_sinks_before_the_bear_hides() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var bear: Node3D = field.bears[0]
	field.kill_bear(bear)
	assert_bool(bear.alive).is_false()
	assert_bool(bear.visible).is_true()
	bear.step(0.07, field.bears)
	bear.step(0.10, field.bears)
	# The body pops and rolls above the snow first, then sinks.
	assert_float(bear.position.y).is_equal_approx(0.0, 0.001)
	assert_float(bear.scale.x).is_greater(1.1)
	bear.step(0.55, field.bears)
	assert_float(bear.position.y).is_less(-0.1)
	assert_bool(bear.visible).is_true()
	var body: Node3D = bear.get_child(0) as Node3D
	assert_float(Vector2(body.position.x, body.position.z).length()).is_greater(0.8)
	bear.step(0.30, field.bears)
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


func test_the_flinch_clip_plays_through_and_the_body_recoils() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var player: Node3D = main.get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	player.global_position = bear.global_position + Vector3(0.0, 0.0, 2.5)
	bear.take_hit(1, player.global_position)
	bear.step(0.05, field.bears)
	bear.step(0.10, field.bears)
	assert_str(str(bear.get("_playing"))).is_equal("flinch")
	var body: Node3D = bear.get("_body") as Node3D
	assert_float(body.position.length()).is_greater(0.08)
	bear.step(0.5, field.bears)
	bear.step(0.05, field.bears)
	assert_str(str(bear.get("_playing"))).is_not_equal("flinch")
	assert_float(body.position.length()).is_equal_approx(0.0, 0.001)


func test_hits_throw_sparks_and_show_health_pips() -> void:
	var main: Node = await _open()
	var fx: Node = main.get_node("Feedback")
	var bear: Node3D = main.get_node("BearField").bears[0]
	var before: int = fx.get_child_count()
	bear.take_hit(1, bear.global_position + Vector3.BACK)
	Events.bear_hit.emit(bear, bear.global_position)
	fx.step(0.05)
	assert_int(fx.live_sparks()).is_equal(int(Config.FEEDBACK["spark_hit"]))
	var pips: PackedFloat32Array = fx.get("_pip_buf")
	assert_float(pips[0]).is_equal(0.0)
	Events.swing_started.emit()
	fx.step(float(Config.FEEDBACK["slash_from"]) + 0.05)
	assert_bool((fx.get_node("Slash") as Node3D).visible).is_true()
	main.get_node("BearField").kill_bear(bear)
	fx.step(1.0)
	assert_int(fx.live_sparks()).is_equal(0)
	pips = fx.get("_pip_buf")
	assert_float(pips[0]).is_equal(0.0)
	assert_int(fx.get_child_count()).is_equal(before)
