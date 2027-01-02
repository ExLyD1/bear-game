extends GdUnitTestSuite
## F2.3: automatic swings hit a front arc and kill a polar bear in three hits.


func _open() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var combat: Node = main.get_node("Player/Combat")
	combat.set_physics_process(false)
	return main


func _stand_by(main: Node, bear: Node3D, offset: Vector3) -> void:
	var player: Node3D = main.get_node("Player") as Node3D
	var field: Node = main.get_node("BearField")
	for other: Node3D in field.bears:
		if other != bear:
			other.global_position += Vector3(0.0, 0.0, -30.0)
	player.global_position = bear.global_position + offset
	player.rotation.y = atan2(-offset.x, -offset.z)


func test_a_bear_at_the_keep_off_gap_can_still_be_hit() -> void:
	assert_float(float(Config.COMBAT["start_range"])).is_greater(float(Config.BEARS["player_gap"]))
	assert_float(float(Config.COMBAT["hit_radius"])).is_greater_equal(float(Config.BEARS["player_gap"]))


func test_no_swing_without_a_target() -> void:
	var main: Node = await _open()
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	player.global_position = Vector3(0.0, 0.0, 4.0)
	for _i: int in 20:
		combat.step(0.05)
	assert_int(combat.swing_count).is_equal(0)


func test_three_hits_kill_a_polar_bear() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var bear: Node3D = field.bears[0]
	_stand_by(main, bear, Vector3(1.6, 0.0, 0.2))
	var interval: float = float(Config.COMBAT["swing_interval"])
	for _hit: int in 3:
		combat.step(0.01)
		combat.step(0.24)
		combat.step(interval - 0.20)
	assert_bool(bear.alive).is_false()
	assert_int(combat.swing_count).is_equal(3)


func test_the_arc_and_radius_include_and_exclude() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var front: Node3D = field.bears[0]
	var behind: Node3D = field.bears[1]
	var far: Node3D = field.bears[2]
	for other: Node3D in field.bears:
		if other != front and other != behind and other != far:
			other.global_position += Vector3(0.0, 0.0, -30.0)
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid)
	player.rotation.y = 0.0
	front.global_position = Vector3(1.5, 0.0, mid)
	behind.global_position = Vector3(-2.5, 0.0, mid)
	far.global_position = Vector3(float(Config.COMBAT["hit_radius"]) + 0.4, 0.0, mid)
	var front_hp: int = front.hp
	var behind_hp: int = behind.hp
	var far_hp: int = far.hp
	combat.step(0.01)
	player.rotation.y = atan2(1.0, 0.0)
	combat.step(0.24)
	assert_int(front.hp).is_equal(front_hp - 1)
	assert_int(behind.hp).is_equal(behind_hp)
	assert_int(far.hp).is_equal(far_hp)


func test_two_bears_in_reach_are_both_hit() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var left: Node3D = field.bears[0]
	var right: Node3D = field.bears[1]
	for other: Node3D in field.bears:
		if other != left and other != right:
			other.global_position += Vector3(0.0, 0.0, -30.0)
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid)
	player.rotation.y = atan2(1.0, 0.0)
	left.global_position = Vector3(1.5, 0.0, mid - 0.6)
	right.global_position = Vector3(1.5, 0.0, mid + 0.6)
	combat.step(0.01)
	player.rotation.y = atan2(1.0, 0.0)
	combat.step(0.24)
	assert_int(left.hp).is_equal(2)
	assert_int(right.hp).is_equal(2)


func test_combat_facing_turns_toward_the_bear() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	# Alone, so the pack aim does not pull the facing off this one bear.
	for other: Node3D in field.bears:
		if other != bear:
			other.global_position += Vector3(0.0, 0.0, -30.0)
	player.global_position = bear.global_position + Vector3(1.6, 0.0, 0.2)
	player.rotation.y = 0.0
	combat.step(0.01)
	assert_int(combat.swing_count).is_equal(1)
	var desired: float = atan2(-1.6, -0.2)
	var after_one: float = absf(wrapf(player.rotation.y - desired, -PI, PI))
	assert_float(after_one).is_less(PI - 0.05)
	assert_float(after_one).is_greater(0.4)
	combat.step(0.16)
	assert_float(absf(wrapf(player.rotation.y - desired, -PI, PI))).is_less(0.12)


func test_swing_rate_does_not_depend_on_frame_rate() -> void:
	var slow: int = await _swings_in_one_second(1.0 / 30.0)
	var fast: int = await _swings_in_one_second(1.0 / 60.0)
	assert_int(slow).is_equal(fast)
	var interval: float = float(Config.COMBAT["swing_interval"])
	assert_int(slow).is_equal(1 + int(floor(0.75 / interval)))


func _swings_in_one_second(delta: float) -> int:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var bear: Node3D = field.bears[0]
	_stand_by(main, bear, Vector3(1.6, 0.0, 0.2))
	var steps: int = int(round(0.75 / delta))
	for _i: int in steps:
		combat.step(delta)
		bear.global_position = (main.get_node("Player") as Node3D).global_position + Vector3(-1.6, 0.0, -0.2)
	var count: int = combat.swing_count
	main.queue_free()
	await get_tree().process_frame
	return count


func test_every_swing_that_starts_can_land() -> void:
	assert_float(float(Config.COMBAT["hit_radius"])).is_greater(float(Config.COMBAT["start_range"]) + float(Config.BEARS["hit_push"]))


func test_no_swing_south_of_the_field() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	for other: Node3D in field.bears:
		if other != bear:
			other.global_position += Vector3(0.0, 0.0, -30.0)
	bear.global_position = Vector3(1.6, 0.0, float(Config.MAP["field_a_max_z"]))
	player.global_position = Vector3(0.0, 0.0, float(Config.MAP["field_a_max_z"]) + 1.6)
	player.rotation.y = PI
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(0)
	player.global_position = Vector3(0.0, 0.0, float(Config.MAP["field_a_max_z"]) - 0.2)
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(1)


func test_no_swing_while_kill_meat_is_still_in_the_air() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	_stand_by(main, field.bears[0], Vector3(1.6, 0.0, 0.2))
	Events.bear_died.emit(player.global_position + Vector3(1.0, 0.0, 0.0))
	for _i: int in 8:
		pool.step(1.0 / 60.0)
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(0)
	pool.call("clear_loose")
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(1)


func test_no_swing_while_nearby_meat_can_still_fit() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var gap: float = float(Config.BEARS["player_gap"])
	_stand_by(main, field.bears[0], Vector3(gap, 0.0, 0.2))
	Events.bear_died.emit(player.global_position + Vector3(1.0, 0.0, 0.0))
	for _i: int in 80:
		pool.step(1.0 / 60.0)
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(0)
	pool.call("clear_loose")
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(1)


func test_no_swing_while_a_steak_is_still_flying() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var pool: Node = main.get_node("MeatPool")
	var gap: float = float(Config.BEARS["player_gap"])
	_stand_by(main, field.bears[0], Vector3(gap, 0.0, 0.2))
	Events.bear_died.emit(player.global_position + Vector3(1.0, 0.0, 0.0))
	for _i: int in 80:
		pool.step(1.0 / 60.0)
	pool.call("begin_pickups", player.global_position, 2)
	pool.step(1.0 / 60.0)
	assert_int(int(pool.call("flying_count"))).is_greater(0)
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(0)
	for _i: int in 80:
		pool.step(1.0 / 60.0)
	pool.call("clear_loose")
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(1)


func test_a_full_pack_swing_kills_only_what_the_pack_can_nearly_hold() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var player: Node3D = main.get_node("Player") as Node3D
	var first: Node3D = field.bears[0]
	var second: Node3D = field.bears[1]
	_stand_by(main, first, Vector3(1.6, 0.0, 0.2))
	second.global_position = player.global_position + Vector3(-1.2, 0.0, 0.0)
	player.rotation.y = atan2(-1.0, 0.0)
	first.hp = 1
	second.hp = 1
	var carry: Node = main.get_node("Carry")
	carry.set("carried", 4)
	combat.step(0.05)
	var interval: float = float(Config.COMBAT["swing_interval"])
	combat.step(interval)
	var living: int = 0
	if first.alive:
		living += 1
	if second.alive:
		living += 1
	assert_int(living).is_equal(1)
	assert_int(first.hp + second.hp).is_greater_equal(1)


func test_no_swing_while_the_stack_is_full() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	_stand_by(main, field.bears[0], Vector3(1.6, 0.0, 0.2))
	Events.stack_changed.emit(5, 5)
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(0)
	Events.stack_changed.emit(0, 5)
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(1)


func test_no_swing_while_the_bear_is_straight_ahead() -> void:
	var main: Node = await _open()
	var field: Node = main.get_node("BearField")
	var combat: Node = main.get_node("Player/Combat")
	var bear: Node3D = field.bears[0]
	_stand_by(main, bear, Vector3(0.0, 0.0, 1.6))
	combat.step(0.05)
	assert_int(combat.swing_count).is_equal(0)
	combat.step(float(Config.COMBAT["flank_wait"]))
	assert_int(combat.swing_count).is_equal(1)


func test_the_spear_stays_on_the_far_side_in_either_direction() -> void:
	var main: Node = await _open()
	var player: Node3D = main.get_node("Player") as Node3D
	var hunter: Node3D = player.get_node("Hunter") as Node3D
	for side: float in [-1.0, 1.0]:
		var aim := Vector3(side, 0.0, 0.0)
		player.rotation.y = atan2(aim.x, aim.z)
		player.choose_hand(aim)
		assert_float(hunter.scale.x * side).is_greater(0.0)
	player.choose_hand(Vector3(-0.36, 0.0, -0.93).normalized())
	assert_float(hunter.scale.x).is_less(0.0)


func test_the_blade_meets_the_bear_when_the_hit_lands() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var player: CharacterBody3D = main.get_node("Player") as CharacterBody3D
	var combat: Node = main.get_node("Player/Combat")
	var field: Node = main.get_node("BearField")
	var bear: Node3D = field.bears[0]
	for other: Node3D in field.bears:
		if other != bear:
			other.global_position += Vector3(0.0, 0.0, -40.0)
			other.set_physics_process(false)
	bear.set_physics_process(false)
	player.global_position = bear.global_position + Vector3(float(Config.BEARS["player_gap"]), 0.0, 0.2)
	player.rotation.y = atan2(-1.0, 0.0)
	var waited: float = 0.0
	var struck: bool = false
	for _i: int in 40:
		await get_tree().physics_frame
		if not bool(combat.get("swinging")):
			continue
		waited += 1.0 / 60.0
		if waited + 0.0001 >= float(Config.COMBAT["damage_at"]):
			struck = true
			break
	assert_bool(struck).is_true()
	var hunter: Node3D = player.get_node("Hunter") as Node3D
	var skel: Skeleton3D = hunter.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bone: int = skel.find_bone("spear")
	var pose: Transform3D = skel.global_transform * skel.get_bone_global_pose(bone)
	var tip: Vector3 = pose * Vector3(0.0, -1.48, 0.0)
	var planar: float = Vector2(tip.x - bear.global_position.x, tip.z - bear.global_position.z).length()
	assert_float(tip.y).is_greater(0.35)
	assert_float(planar).is_less(0.85)
