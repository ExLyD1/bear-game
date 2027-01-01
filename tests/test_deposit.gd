extends GdUnitTestSuite
## F3.4: standing in the drop zone pours the stack into the first fire.


func _open() -> Node:
	GameState.set_capacity(int(Config.CARRY["start_capacity"]))
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	return main


func _fill_stack(main: Node) -> void:
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var carry: Node = main.get_node("Carry")
	Events.bear_died.emit(player.global_position)
	Events.bear_died.emit(player.global_position)
	Events.bear_died.emit(player.global_position)
	for _i: int in 90:
		pool.step(1.0 / 60.0)
		carry.step(1.0 / 60.0)
	for piece: Node3D in pool.pieces:
		if piece.visible:
			player.global_position = Vector3(piece.global_position.x, player.global_position.y, piece.global_position.z)
			for _j: int in 30:
				pool.step(1.0 / 60.0)
				carry.step(1.0 / 60.0)


func test_standing_in_the_drop_zone_pours_meat_into_the_fire() -> void:
	var main: Node = await _open()
	_fill_stack(main)
	var carry: Node = main.get_node("Carry")
	var fire: Node = main.get_node("Fire1")
	var deposit: Node = main.get_node("Deposit")
	var player: Node3D = main.get_node("Player") as Node3D
	assert_int(carry.carried).is_greater(0)
	var before: int = carry.carried
	player.global_position = Config.MAP["drop_zone"]
	var pour_frames: int = int((float(Config.COOKING["deposit_slow"]) * float(before) + 0.8) * 60.0)
	for _i: int in pour_frames:
		deposit.step(1.0 / 60.0)
		carry.step(1.0 / 60.0)
	assert_int(carry.carried).is_equal(0)
	assert_int(fire.raw).is_equal(before)


func test_standing_outside_the_drop_zone_keeps_the_stack() -> void:
	var main: Node = await _open()
	_fill_stack(main)
	var carry: Node = main.get_node("Carry")
	var fire: Node = main.get_node("Fire1")
	var deposit: Node = main.get_node("Deposit")
	var player: Node3D = main.get_node("Player") as Node3D
	var before: int = carry.carried
	player.global_position = Vector3(4.0, 0.0, 4.0)
	for _i: int in 60:
		deposit.step(1.0 / 60.0)
	assert_int(carry.carried).is_equal(before)
	assert_int(fire.raw).is_equal(0)


func test_poured_meat_leaves_from_the_top_of_the_stack() -> void:
	var main: Node = await _open()
	_fill_stack(main)
	var carry: Node = main.get_node("Carry")
	var deposit: Node = main.get_node("Deposit")
	var fire: Node3D = main.get_node("Fire1") as Node3D
	var player: Node3D = main.get_node("Player") as Node3D
	player.global_position = Config.MAP["drop_zone"]
	carry.step(1.0 / 60.0)
	var top: Node3D = carry.get_node("Stack_%d" % (int(carry.carried) - 1)) as Node3D
	var from: Vector3 = top.global_position
	deposit.step(1.0 / 60.0)
	var bit: Node3D = deposit.get_node("Pour_0") as Node3D
	assert_bool(bit.visible).is_true()
	assert_float(bit.global_position.distance_to(from)).is_less(0.05)
	fire.flare()
	fire._process(0.01)
	assert_vector(fire.scale).is_equal(Vector3.ONE)


func test_meat_the_fire_cannot_hold_stays_on_the_back() -> void:
	var main: Node = await _open()
	var carry: Node = main.get_node("Carry")
	var fire: Node = main.get_node("Fire1")
	var deposit: Node = main.get_node("Deposit")
	var limit: int = int(Config.COOKING["raw_limit"])
	fire.raw = limit - 8
	GameState.set_capacity(50)
	carry.carried = 50
	(main.get_node("Player") as Node3D).global_position = Config.MAP["drop_zone"]
	for _i: int in 240:
		deposit.step(1.0 / 60.0)
		fire._process(1.0 / 60.0)
	assert_int(fire.raw).is_less_equal(limit)
	assert_int(carry.carried).is_greater(0)
	GameState.set_capacity(int(Config.CARRY["start_capacity"]))


func test_a_poured_steak_stays_above_the_path() -> void:
	var main: Node = await _open()
	_fill_stack(main)
	var carry: Node = main.get_node("Carry")
	var deposit: Node = main.get_node("Deposit")
	var fire: Node3D = main.get_node("Fire1") as Node3D
	var player: Node3D = main.get_node("Player") as Node3D
	# Filling the stack can walk the hunter through the drop zone and start a low pour.
	player.global_position = Vector3(4.0, 0.0, 4.0)
	for _clear: int in 40:
		deposit.step(1.0 / 60.0)
	player.global_position = Config.MAP["drop_zone"]
	carry.step(1.0 / 60.0)
	assert_int(int(carry.get("carried"))).is_greater(0)
	var floor_y: float = float(Config.COOKING["deposit_floor"])
	var saw_flight: bool = false
	for _i: int in 8:
		deposit.step(1.0 / 60.0)
	for _i: int in 32:
		deposit.step(1.0 / 60.0)
		for child: Node in deposit.get_children():
			var bit: MeshInstance3D = child as MeshInstance3D
			if bit == null or not str(bit.name).begins_with("Pour_") or not bit.visible or bit.mesh == null:
				continue
			var gap: float = Vector2(bit.global_position.x - fire.global_position.x, bit.global_position.z - fire.global_position.z).length()
			var from_hunter: float = Vector2(bit.global_position.x - player.global_position.x, bit.global_position.z - player.global_position.z).length()
			# The first frames lift off the stack. After that the steak stays above the path.
			if gap > 1.4 and from_hunter > 1.8:
				saw_flight = true
				assert_float(bit.global_position.y).is_greater_equal(floor_y - 0.02)
	assert_bool(saw_flight).is_true()


func test_a_small_pour_keeps_its_pieces_apart() -> void:
	var main: Node = await _open()
	var carry: Node = main.get_node("Carry")
	var deposit: Node = main.get_node("Deposit")
	carry.carried = 5
	(main.get_node("Player") as Node3D).global_position = Config.MAP["drop_zone"]
	var watch: int = int((float(Config.COOKING["deposit_slow"]) * 5.0 + 0.6) * 60.0)
	for _i: int in watch:
		deposit.step(1.0 / 60.0)
		var most_in_air: int = int(ceili(float(Config.COOKING["deposit_flight"]) / float(Config.COOKING["deposit_fast"])))
		assert_int(deposit._in_air).is_less_equal(most_in_air)
	var fire: Node = main.get_node("Fire1")
	fire._process(1.0)
	var piece: Node3D = fire.get_node("Raw_0") as Node3D
	var cols: int = int(Config.COOKING["rack_cols"])
	var slot_x: float = float(Config.COOKING["rack_offset_x"]) + (0.0 - float(cols - 1) * 0.5) * float(Config.COOKING["rack_col_gap"])
	assert_float(piece.position.x).is_equal_approx(slot_x, 0.01)


func test_the_fire_burns_raw_so_the_carry_loop_keeps_going() -> void:
	var main: Node = await _open()
	var fire: Node = main.get_node("Fire1")
	var keep: int = int(Config.COOKING["standin_keep"])
	fire.raw = keep + 1
	fire.add_raw()
	assert_int(fire.raw).is_equal(keep + 2)
	fire._process(float(Config.COOKING["standin_cook"]) + 0.05)
	assert_int(fire.raw).is_equal(keep + 1)
	fire._process(float(Config.COOKING["standin_cook"]) * 3.0)
	assert_int(fire.raw).is_equal(keep)
	var shown: int = 0
	for i: int in int(Config.COOKING["rack_shown"]):
		var piece: Node3D = fire.get_node("Raw_%d" % i) as Node3D
		if piece.visible:
			shown += 1
	assert_int(shown).is_equal(int(Config.COOKING["standin_keep"]))
