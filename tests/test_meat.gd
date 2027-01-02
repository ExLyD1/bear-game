extends GdUnitTestSuite
## F3.1: a dead polar bear drops two pooled steaks that bounce and settle.


func _open() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	return main


func test_a_death_drops_two_pieces_that_settle() -> void:
	var main: Node = await _open()
	var pool: Node = main.get_node("MeatPool")
	var before: int = pool.get_child_count()
	Events.bear_died.emit(Vector3(0.0, 0.0, -12.0))
	assert_int(pool.living_count()).is_equal(2)
	for piece: Node3D in pool.pieces:
		if piece.visible:
			assert_float(piece.rotation.x).is_equal_approx(float(Config.CARRY["rest_tilt"]), 0.01)
	var peak: float = 0.0
	for _step: int in 140:
		pool.step(1.0 / 60.0)
		for piece: Node3D in pool.pieces:
			if piece.visible:
				peak = maxf(peak, piece.global_position.y)
	assert_float(peak).is_greater(float(Config.CARRY["spawn_y"]) + 0.2)
	for piece: Node3D in pool.pieces:
		if piece.visible:
			assert_float(piece.global_position.y).is_less(float(Config.CARRY["rest_y"]) + 0.04)
			assert_float(piece.rotation.x).is_equal_approx(float(Config.CARRY["rest_tilt"]), 0.01)
	assert_int(pool.get_child_count()).is_equal(before)


func test_leftover_meat_fades_and_leaves_after_its_lifetime() -> void:
	var main: Node = await _open()
	var pool: Node = main.get_node("MeatPool")
	Events.bear_died.emit(Vector3(0.0, 0.0, -12.0))
	var lifetime: float = float(Config.CARRY["lifetime"])
	var fade_time: float = float(Config.CARRY["fade_time"])
	var steps: int = int((lifetime - fade_time * 0.5) * 60.0)
	for _step: int in steps:
		pool.step(1.0 / 60.0)
	var shrinking: bool = false
	for piece: Node3D in pool.pieces:
		if piece.visible and piece.scale.x < float(Config.CARRY["piece_scale"]):
			shrinking = true
	assert_bool(shrinking).is_true()
	for _step: int in int(fade_time * 60.0) + 2:
		pool.step(1.0 / 60.0)
	assert_int(pool.living_count()).is_equal(0)


func test_clear_loose_hides_every_live_piece() -> void:
	var main: Node = await _open()
	var pool: Node = main.get_node("MeatPool")
	Events.bear_died.emit(Vector3(0.0, 0.0, -12.0))
	assert_int(pool.living_count()).is_equal(2)
	pool.clear_loose()
	assert_int(pool.living_count()).is_equal(0)
	for piece: Node3D in pool.pieces:
		assert_bool(piece.visible).is_false()
		assert_float(piece.position.y).is_equal(float(Config.CARRY["hide_y"]))
		assert_object((piece as MeshInstance3D).mesh).is_null()


func test_the_pool_does_not_grow_past_its_limit() -> void:
	var main: Node = await _open()
	var pool: Node = main.get_node("MeatPool")
	var before: int = pool.get_child_count()
	for _i: int in 80:
		Events.bear_died.emit(Vector3(1.0, 0.0, -11.0))
	assert_int(pool.living_count()).is_less_equal(int(Config.CARRY["loose_limit"]))
	assert_int(pool.get_child_count()).is_equal(before)


func test_meat_lands_quickly_and_close_to_the_kill() -> void:
	var main: Node = await _open()
	var pool: Node = main.get_node("MeatPool")
	var field: Node = main.get_node("BearField")
	var at := Vector3(0.0, 0.0, (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5)
	# Open snow. A bear standing near the kill shoves the steak past the landing radius.
	for bear: Node3D in field.bears:
		bear.global_position = Vector3(6.5, 0.0, float(Config.MAP["field_a_min_z"]) + 0.6)
		bear.set_physics_process(false)
	Events.bear_died.emit(at)
	for _step: int in 72:
		pool.step(1.0 / 60.0)
	for piece: Node3D in pool.pieces:
		if piece.visible:
			assert_float(piece.global_position.y).is_less(float(Config.CARRY["rest_y"]) + 0.04)
			assert_float(piece.rotation.x).is_equal_approx(float(Config.CARRY["rest_tilt"]), 0.01)
			assert_float(piece.global_position.distance_to(at)).is_less(3.4)


func test_kill_meat_lands_off_the_hunter() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var field: Node = main.get_node("BearField")
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	var stop: float = float(Config.BEARS["approach_stop"])
	player.global_position = Vector3(0.0, 0.0, mid + stop)
	var at := Vector3(0.0, 0.0, mid)
	for bear: Node3D in field.bears:
		bear.global_position = Vector3(6.5, 0.0, float(Config.MAP["field_a_min_z"]) + 0.6)
		bear.set_physics_process(false)
	pool.call("begin_pickups", player.global_position, 0)
	Events.bear_died.emit(at)
	for _step: int in 72:
		pool.step(1.0 / 60.0)
	for piece: Node3D in pool.pieces:
		if piece.visible:
			var from_hunter: float = piece.global_position.distance_to(player.global_position)
			# A full pack leaves the extra steak off the boots. It may sit outside the magnet.
			assert_float(from_hunter).is_greater(float(Config.CARRY["foot_clear"]) - 0.05)
			assert_float(piece.global_position.distance_to(at)).is_greater(1.6)
			# The boot push can carry a leftover past the old 5.2 m ring around the kill.
			assert_float(piece.global_position.distance_to(at)).is_less(float(Config.CARRY["foot_clear"]) + stop + 1.4)


func test_settled_meat_stays_off_a_dying_bear() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var pool: Node = main.get_node("MeatPool")
	var bear: Node3D = field.bears[0]
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	bear.global_position = Vector3(0.0, 0.0, mid)
	bear.set_physics_process(false)
	bear.call("kill")
	Events.bear_died.emit(bear.global_position)
	for _step: int in 80:
		pool.step(1.0 / 60.0)
	var clear: float = float(Config.CARRY["bear_clear"])
	for piece: Node3D in pool.pieces:
		if not piece.visible:
			continue
		var gap: float = Vector2(piece.global_position.x - bear.global_position.x, piece.global_position.z - bear.global_position.z).length()
		assert_float(gap).is_greater_equal(clear - 0.02)


func test_settled_field_meat_stays_off_the_path_home() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var south: float = float(Config.MAP["field_a_max_z"])
	player.global_position = Vector3(0.0, 0.0, south - 0.4)
	pool.call("begin_pickups", player.global_position, 0)
	Events.bear_died.emit(Vector3(0.0, 0.0, south - 1.2))
	for _step: int in 80:
		pool.step(1.0 / 60.0)
	for piece: Node3D in pool.pieces:
		if piece.visible:
			assert_float(piece.global_position.z).is_less_equal(south)


func test_a_full_pack_keeps_a_leftover_off_the_boots() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var field: Node = main.get_node("BearField")
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid)
	for bear: Node3D in field.bears:
		bear.global_position = Vector3(6.5, 0.0, float(Config.MAP["field_a_min_z"]) + 0.6)
		bear.set_physics_process(false)
	pool.call("begin_pickups", player.global_position, 0)
	Events.bear_died.emit(player.global_position + Vector3(0.4, 0.0, -0.3))
	for _step: int in 80:
		pool.step(1.0 / 60.0)
	var foot: float = float(Config.CARRY["foot_clear"])
	var seen: int = 0
	for piece: Node3D in pool.pieces:
		if not piece.visible:
			continue
		seen += 1
		var gap: float = Vector2(piece.global_position.x - player.global_position.x, piece.global_position.z - player.global_position.z).length()
		assert_float(gap).is_greater_equal(foot - 0.05)
	assert_int(seen).is_equal(2)


func test_leftovers_sit_deeper_once_the_hunter_walks_home() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var south: float = float(Config.MAP["field_a_max_z"])
	player.global_position = Vector3(0.0, 0.0, south - 0.4)
	pool.call("begin_pickups", player.global_position, 0)
	Events.bear_died.emit(Vector3(0.0, 0.0, south - 2.0))
	for _step: int in 80:
		pool.step(1.0 / 60.0)
	player.global_position = Vector3(0.0, 0.0, south + 5.0)
	pool.call("begin_pickups", player.global_position, 0)
	# Room 0 is a full stack. The walk home is when leftovers leave the path.
	for _step: int in 8:
		pool.step(1.0 / 60.0)
	var deep: float = south - float(Config.CARRY["path_clear"])
	var side: float = float(Config.CARRY["path_side"])
	for piece: Node3D in pool.pieces:
		if piece.visible:
			assert_float(piece.global_position.z).is_less_equal(deep + 0.02)
			assert_float(absf(piece.global_position.x)).is_greater_equal(side - 0.02)


func test_settled_meat_stays_off_a_living_bear() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var pool: Node = main.get_node("MeatPool")
	var bear: Node3D = field.bears[0]
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	bear.global_position = Vector3(0.0, 0.0, mid)
	bear.set_physics_process(false)
	for other: Node3D in field.bears:
		if other != bear:
			other.global_position = Vector3(6.5, 0.0, float(Config.MAP["field_a_min_z"]) + 0.6)
			other.set_physics_process(false)
	Events.bear_died.emit(bear.global_position + Vector3(0.4, 0.0, 0.0))
	for _step: int in 80:
		pool.step(1.0 / 60.0)
	var clear: float = float(Config.CARRY["bear_clear"])
	for piece: Node3D in pool.pieces:
		if not piece.visible:
			continue
		var gap: float = Vector2(piece.global_position.x - bear.global_position.x, piece.global_position.z - bear.global_position.z).length()
		assert_float(gap).is_greater_equal(clear - 0.02)


func test_pickup_flight_rises_and_bows_off_the_hunter() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid)
	var field: Node = main.get_node("BearField")
	for bear: Node3D in field.bears:
		bear.global_position = Vector3(6.5, 0.0, float(Config.MAP["field_a_min_z"]) + 0.6)
		bear.set_physics_process(false)
	Events.bear_died.emit(player.global_position + Vector3(1.1, 0.0, 0.0))
	for _step: int in 80:
		pool.step(1.0 / 60.0)
	pool.call("begin_pickups", player.global_position, 2)
	var saw_arc: bool = false
	for _step: int in 40:
		pool.step(1.0 / 60.0)
		if bool(pool.call("readable_flight")):
			saw_arc = true
			break
	assert_bool(saw_arc).is_true()
	assert_float(float(pool.call("highest_flying_y"))).is_greater(2.3)


func test_kill_meat_leaves_the_corpse_in_the_first_quarter_second() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var field: Node = main.get_node("BearField")
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid + 1.2)
	var at := Vector3(0.0, 0.0, mid)
	for bear: Node3D in field.bears:
		bear.global_position = Vector3(6.5, 0.0, float(Config.MAP["field_a_min_z"]) + 0.6)
		bear.set_physics_process(false)
	pool.call("begin_pickups", player.global_position, 0)
	Events.bear_died.emit(at)
	for _step: int in 15:
		pool.step(1.0 / 60.0)
	var seen: int = 0
	for piece: Node3D in pool.pieces:
		if piece.visible:
			seen += 1
			assert_float(piece.global_position.distance_to(at)).is_greater(0.85)
			var from_hunter: float = Vector2(piece.global_position.x - player.global_position.x, piece.global_position.z - player.global_position.z).length()
			assert_float(from_hunter).is_greater(0.85)
			assert_float(piece.global_position.z).is_greater(player.global_position.z)
	assert_int(seen).is_equal(2)

