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
	Events.bear_died.emit(player.global_position + Vector3(8.0, 0.0, 0.0))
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


func test_stacked_steaks_stand_taller_than_one_cut() -> void:
	# meat.glb is 0.34 m thick. A tighter gap turns the tower into one striped column.
	assert_float(float(Config.CARRY["stack_piece_h"])).is_greater(0.40)


func test_the_first_steak_sits_on_the_pack() -> void:
	# The shelf in tools/blender/make_hunter.py is 1.30 up and 0.40 behind.
	var visual: float = float(Config.PLAYER["visual_scale"])
	assert_float(float(Config.CARRY["stack_base"])).is_equal_approx(1.30 * visual, 0.01)
	assert_float(float(Config.CARRY["stack_back"])).is_equal_approx(0.40 * visual, 0.01)
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var carry: Node = main.get_node("Carry")
	Events.bear_died.emit(player.global_position)
	_step(main, 90)
	_walk_over_loose_meat(main)
	assert_int(carry.carried).is_greater_equal(1)
	var first: Node3D = carry.get_node("Stack_0") as Node3D
	assert_bool(first.visible).is_true()
	assert_float(first.global_position.y).is_equal_approx(float(Config.CARRY["stack_base"]), 0.15)
	var shelf: Vector3 = player.shelf_position()
	var side: float = first.global_position.distance_to(Vector3(shelf.x, first.global_position.y, shelf.z))
	assert_float(side).is_equal_approx(float(Config.CARRY["stack_side"]), 0.08)


func test_running_bends_the_top_and_keeps_the_base_on_the_pack() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var carry: Node = main.get_node("Carry")
	for _i: int in 3:
		Events.bear_died.emit(player.global_position)
	_step(main, 90)
	_walk_over_loose_meat(main)
	assert_int(carry.carried).is_equal(5)
	carry.settle_stack()
	for _i: int in 40:
		player.global_position.x += 4.5 / 60.0
		carry.step(1.0 / 60.0)
	var shelf: Vector3 = player.shelf_position()
	var side: Vector3 = player.global_transform.basis.x * float(Config.CARRY["stack_side"])
	var base: Node3D = carry.get_node("Stack_0") as Node3D
	var top: Node3D = carry.get_node("Stack_4") as Node3D
	assert_float(base.global_position.distance_to(shelf + side)).is_less(0.01)
	assert_float(top.global_position.x).is_less(base.global_position.x - 0.1)
	var mid_piece: Node3D = carry.get_node("Stack_2") as Node3D
	assert_float(mid_piece.global_position.x).is_less(base.global_position.x - 0.05)
	assert_float(top.global_position.x).is_less(mid_piece.global_position.x - 0.05)
	var tag: Label3D = carry.get_node("CarryTag") as Label3D
	var slot: Vector3 = carry.stack_top()
	assert_float(tag.global_position.x).is_equal_approx(slot.x + float(Config.CARRY["tag_side"]), 0.01)
	assert_float(tag.global_position.y).is_greater(slot.y)


func test_a_hunter_who_stands_still_collects_the_kill() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var carry: Node = main.get_node("Carry")
	player.global_position = Vector3(0.0, 0.0, -23.0)
	_step(main, 2)
	Events.bear_died.emit(player.global_position + Vector3(float(Config.COMBAT["hit_radius"]), 0.0, 0.0))
	_step(main, 100)
	_walk_over_loose_meat(main)
	assert_int(carry.carried).is_equal(2)


func test_the_tower_keeps_growing_past_twenty() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var carry: Node = main.get_node("Carry")
	GameState.set_capacity(50)
	carry.carried = 20
	_step(main, 2)
	var shelf: Vector3 = player.shelf_position()
	var mid: float = (carry.stack_top() as Vector3).y - shelf.y
	carry.carried = 50
	_step(main, 2)
	assert_int(carry.visible_stack_count()).is_equal(int(Config.CARRY["stack_drawn"]))
	assert_float((carry.stack_top() as Vector3).y - shelf.y).is_greater(mid * 1.4)
	GameState.set_capacity(int(Config.CARRY["start_capacity"]))
