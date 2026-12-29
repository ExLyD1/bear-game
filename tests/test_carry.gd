extends GdUnitTestSuite
## F3.2: meat flies to the hunter inside 1.6 m, capacity holds, FULL shows when full.


func _open() -> Node:
	GameState.set_capacity(int(Config.CARRY["start_capacity"]))
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	return main


func _step(main: Node, frames: int) -> void:
	var pool: Node = main.get_node("MeatPool")
	var carry: Node = main.get_node("Carry")
	for _i: int in frames:
		pool.step(1.0 / 60.0)
		carry.step(1.0 / 60.0)


func _walk_over_loose_meat(main: Node) -> void:
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	for piece: Node3D in pool.pieces:
		if piece.visible:
			player.global_position = Vector3(piece.global_position.x, player.global_position.y, piece.global_position.z)
			_step(main, 55)


func test_nearby_settled_meat_flies_to_the_hunter() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var carry: Node = main.get_node("Carry")
	Events.bear_died.emit(player.global_position)
	_step(main, 90)
	_walk_over_loose_meat(main)
	assert_int(carry.carried).is_equal(2)
	assert_int(pool.living_count()).is_equal(0)


func test_meat_outside_the_magnet_stays_on_the_ground() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var carry: Node = main.get_node("Carry")
	var far: Vector3 = player.global_position + Vector3(8.0, 0.0, 0.0)
	Events.bear_died.emit(far)
	_step(main, 90)
	assert_int(carry.carried).is_equal(0)
	assert_int(pool.living_count()).is_equal(2)


func test_capacity_is_respected_and_full_tag_shows() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var carry: Node = main.get_node("Carry")
	for _i: int in 4:
		Events.bear_died.emit(player.global_position)
	_step(main, 90)
	_walk_over_loose_meat(main)
	assert_int(carry.carried).is_equal(int(Config.CARRY["start_capacity"]))
	assert_int(pool.living_count()).is_greater(0)
	var tag: Label3D = carry.get_node("CarryTag") as Label3D
	assert_bool(tag.visible).is_true()
	assert_str(tag.text).is_equal("FULL")
	assert_int(carry.visible_stack_count()).is_equal(int(Config.CARRY["start_capacity"]))


func test_the_stack_shows_one_piece_per_carried_steak() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var carry: Node = main.get_node("Carry")
	Events.bear_died.emit(player.global_position)
	_step(main, 90)
	_walk_over_loose_meat(main)
	assert_int(carry.carried).is_equal(2)
	assert_int(carry.visible_stack_count()).is_equal(2)


func test_a_landing_squashes_the_stack() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var carry: Node = main.get_node("Carry")
	Events.bear_died.emit(player.global_position)
	_step(main, 90)
	var pool: Node = main.get_node("MeatPool")
	for piece_on_ground: Node3D in pool.pieces:
		if piece_on_ground.visible:
			player.global_position = Vector3(piece_on_ground.global_position.x, player.global_position.y, piece_on_ground.global_position.z)
			break
	var landed: bool = false
	for _i: int in 70:
		_step(main, 1)
		if carry.carried > 0:
			landed = true
			break
	assert_bool(landed).is_true()
	var piece: Node3D = carry.get_node("Stack_0") as Node3D
	assert_bool(piece.visible).is_true()
	assert_float(piece.scale.y).is_less(float(Config.CARRY["stack_scale"]))


func test_the_first_steak_sits_above_the_hood() -> void:
	var hood_top: float = 1.60 * float(Config.PLAYER["visual_scale"])
	assert_float(float(Config.CARRY["stack_base"])).is_greater(hood_top)
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var carry: Node = main.get_node("Carry")
	Events.bear_died.emit(player.global_position)
	_step(main, 90)
	_walk_over_loose_meat(main)
	assert_int(carry.carried).is_greater_equal(1)
	var first: Node3D = carry.get_node("Stack_0") as Node3D
	assert_bool(first.visible).is_true()
	assert_float(first.global_position.y).is_greater_equal(float(Config.CARRY["stack_base"]) - 0.02)
