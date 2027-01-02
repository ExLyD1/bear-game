extends GdUnitTestSuite
## F2.2: field A holds a pool of wandering polar bears that look and respawn.


func _open_field() -> Node:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	return main.get_node("BearField")


func test_field_a_spawns_six_bears_inside_the_field() -> void:
	var field: Node = await _open_field()
	assert_int(field.living_count()).is_equal(int(Config.BEARS["field_a_count"]))
	assert_int(field.bears.size()).is_equal(6)
	var gap: float = float(Config.BEARS["spawn_gap"]) - 0.05
	for i: int in field.bears.size():
		var bear: Node3D = field.bears[i]
		assert_float(bear.global_position.x).is_between(float(Config.MAP["field_a_min_x"]), float(Config.MAP["field_a_max_x"]))
		assert_float(bear.global_position.z).is_between(float(Config.MAP["field_a_min_z"]), float(Config.MAP["field_a_max_z"]))
		assert_int(bear.hp).is_equal(3)
		for j: int in range(i + 1, field.bears.size()):
			var other: Node3D = field.bears[j]
			var dx: float = bear.global_position.x - other.global_position.x
			var dz: float = bear.global_position.z - other.global_position.z
			assert_float(sqrt(dx * dx + dz * dz)).is_greater_equal(gap)


func test_bears_stay_inside_the_field_while_wandering() -> void:
	var field: Node = await _open_field()
	for _step: int in 40:
		field.step(0.2)
	for bear: Node3D in field.bears:
		assert_float(bear.global_position.x).is_between(float(Config.MAP["field_a_min_x"]) - 0.01, float(Config.MAP["field_a_max_x"]) + 0.01)
		assert_float(bear.global_position.z).is_between(float(Config.MAP["field_a_min_z"]) - 0.01, float(Config.MAP["field_a_max_z"]) + 0.01)
	assert_int(field.living_count()).is_equal(6)
	assert_int(field.living_count()).is_less_equal(int(Config.BEARS["field_a_count"]))


func test_a_near_bear_turns_to_look_at_the_hunter() -> void:
	var field: Node = await _open_field()
	var main: Node = field.get_parent()
	var player: Node3D = main.get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	bear.curious = false
	player.global_position = Vector3(0.0, 0.0, mid + float(Config.BEARS["fight_range"]) + 0.3)
	bear.global_position = Vector3(0.0, 0.0, mid)
	bear.rotation.y = PI
	for _step: int in 20:
		bear.step(0.1, field.bears)
	assert_int(bear.state).is_equal(bear.State.LOOK)
	assert_float(bear.global_transform.basis.z.z).is_greater(0.85)


func test_a_bear_steps_aside_when_the_hunter_stands_on_it() -> void:
	var field: Node = await _open_field()
	var main: Node = field.get_parent()
	var player: Node3D = main.get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid)
	bear.global_position = Vector3(0.1, 0.0, mid)
	var none: Array[Node3D] = []
	bear.step(1.0 / 60.0, none)
	# It clears the body at once, then gives way over a few frames.
	assert_float(bear.global_position.x).is_between(1.0, float(Config.BEARS["player_gap"]) - 0.1)
	for _i: int in 20:
		bear.step(1.0 / 60.0, none)
	var dx: float = bear.global_position.x - player.global_position.x
	var dz: float = bear.global_position.z - player.global_position.z
	assert_float(sqrt(dx * dx + dz * dz)).is_greater_equal(float(Config.BEARS["player_gap"]) - 0.02)


func test_a_killed_bear_climbs_back_between_six_and_eight_seconds() -> void:
	var field: Node = await _open_field()
	var before: int = field.get_child_count()
	var bear: Node3D = field.bears[0]
	field.kill_bear(bear)
	assert_bool(bear.alive).is_false()
	assert_int(field.living_count()).is_equal(5)
	field.step(5.9)
	assert_bool(bear.alive).is_false()
	field.step(2.2)
	assert_bool(bear.alive).is_true()
	assert_int(field.living_count()).is_equal(6)
	assert_int(field.get_child_count()).is_equal(before)


func test_the_field_returns_to_two_living_bears_within_three_seconds() -> void:
	var field: Node = await _open_field()
	for i: int in 5:
		field.kill_bear(field.bears[i])
	assert_int(field.living_count()).is_equal(1)
	field.step(3.05)
	assert_int(field.living_count()).is_greater_equal(2)


func test_hit_burst_is_a_small_snow_puff_that_can_be_cleared() -> void:
	var field: Node = await _open_field()
	var puff_node: MultiMeshInstance3D = field.get_node("RespawnPuffs") as MultiMeshInstance3D
	assert_object(puff_node).is_not_null()
	var mesh: SphereMesh = puff_node.multimesh.mesh as SphereMesh
	assert_object(mesh).is_not_null()
	assert_float(mesh.radius).is_less(0.45)
	field.call("clear_puffs")
	field.call("_burst", Vector3(0.0, 0.0, -18.0), float(Config.BEARS["hit_puff_scale"]))
	field.step(0.05)
	var puff_ages: PackedFloat32Array = field.get("_puff_age")
	var scales: PackedFloat32Array = field.get("_puff_scale")
	var buf: PackedFloat32Array = field.get("_puff_buf")
	var live: bool = false
	var live_scale: float = 0.0
	for i: int in puff_ages.size():
		if puff_ages[i] >= 0.0:
			live = true
			live_scale = buf[i * 12]
			assert_float(scales[i]).is_equal_approx(float(Config.BEARS["hit_puff_scale"]), 0.001)
	assert_bool(live).is_true()
	assert_float(live_scale).is_less(0.7)
	assert_float(float(Config.BEARS["hit_puff_scale"])).is_less(float(Config.BEARS["respawn_puff_scale"]))
	field.call("clear_puffs")
	var main: Node = field.get_parent()
	var player: Node3D = main.get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	player.global_position = Vector3(0.4, 0.0, -17.0)
	bear.global_position = Vector3(-0.9, 0.0, -19.0)
	Events.bear_hit.emit(bear, bear.global_position)
	field.step(0.05)
	var spray_ages: PackedFloat32Array = field.get("_puff_age")
	var spray_live: int = 0
	for i: int in spray_ages.size():
		if spray_ages[i] >= 0.0:
			spray_live += 1
	assert_int(spray_live).is_equal(int(Config.BEARS["hit_puff_count"]))
	field.call("clear_puffs")
	var ages: PackedFloat32Array = field.get("_puff_age")
	for i: int in ages.size():
		assert_float(ages[i]).is_less(0.0)


func test_two_hundred_deaths_create_no_new_nodes() -> void:
	var field: Node = await _open_field()
	var before: int = field.get_child_count()
	for _round: int in 40:
		for bear: Node3D in field.bears:
			field.kill_bear(bear)
		field.step(8.2)
		field.step(0.8)
	assert_int(field.get_child_count()).is_equal(before)
	assert_int(field.bears.size()).is_equal(6)
	assert_int(field.living_count()).is_equal(6)


func test_bear_walk_and_idle_clips_loop() -> void:
	var field: Node = await _open_field()
	var anim: AnimationPlayer = field.bears[0].get("_anim") as AnimationPlayer
	for clip_name: String in ["idle", "walk"]:
		assert_int(anim.get_animation(clip_name).loop_mode).is_equal(Animation.LOOP_LINEAR)
	assert_int(anim.get_animation("flinch").loop_mode).is_equal(Animation.LOOP_NONE)


func test_a_bear_walks_the_way_it_faces() -> void:
	var field: Node = await _open_field()
	var player: Node3D = field.get_parent().get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(-2.5, 0.0, mid)
	bear.global_position = Vector3(2.5, 0.0, mid)
	bear.rotation.y = PI * 0.5
	var none: Array[Node3D] = []
	for _i: int in 120:
		var before: Vector3 = bear.global_position
		bear.step(1.0 / 60.0, none)
		var moved: Vector3 = bear.global_position - before
		if moved.length() > 0.001:
			assert_float(moved.normalized().dot(bear.global_transform.basis.z)).is_greater(0.95)
	assert_float(bear.global_position.distance_to(player.global_position)).is_less_equal(float(Config.COMBAT["start_range"]) + 0.1)


func test_a_whole_pack_notices_the_hunter() -> void:
	var field: Node = await _open_field()
	var player: Node3D = field.get_parent().get_node("Player") as Node3D
	var look: float = float(Config.MAP["bear_look_range"])
	var near: Node3D = field.bears[0]
	var mate: Node3D = field.bears[1]
	var stranger: Node3D = field.bears[3]
	field.set_process(false)
	var south: float = float(Config.MAP["field_a_max_z"]) - 0.3
	player.global_position = Vector3(0.0, 0.0, south)
	for other: Node3D in field.bears:
		other.global_position = Vector3(0.0, 0.0, float(Config.MAP["field_a_min_z"]) - 12.0)
	near.global_position = Vector3(0.0, 0.0, south - look + 1.0)
	mate.global_position = Vector3(1.0, 0.0, south - look - 1.5)
	stranger.global_position = Vector3(-1.0, 0.0, south - look - 1.5)
	var none: Array[Node3D] = []
	mate.step(1.0 / 60.0, none)
	stranger.step(1.0 / 60.0, none)
	assert_int(mate.state).is_equal(mate.State.LOOK)
	assert_int(stranger.state).is_equal(stranger.State.WANDER)


func test_a_fighting_bear_stands_beside_the_hunter() -> void:
	var field: Node = await _open_field()
	var player: Node3D = field.get_parent().get_node("Player") as Node3D
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid)
	var bear: Node3D = field.bears[0]
	bear.global_position = Vector3(0.0, 0.0, mid - 3.0)
	# The rest of the pack stays out of the way, so this checks the beside step alone.
	for other: Node3D in field.bears:
		if other != bear:
			other.global_position = Vector3(6.5, 0.0, float(Config.MAP["field_a_min_z"]) + 0.5)
			other.set_physics_process(false)
	for _i: int in 120:
		bear.step(1.0 / 60.0, field.bears)
	var dx: float = absf(bear.global_position.x - player.global_position.x)
	var dz: float = absf(bear.global_position.z - player.global_position.z)
	assert_float(dx).is_greater(dz)
	assert_float(dx).is_greater(1.4)


func test_a_fighting_pack_keeps_its_spacing() -> void:
	var field: Node = await _open_field()
	var player: Node3D = field.get_parent().get_node("Player") as Node3D
	var mid: float = (float(Config.MAP["field_a_min_z"]) + float(Config.MAP["field_a_max_z"])) * 0.5
	player.global_position = Vector3(0.0, 0.0, mid)
	var pack: Array[Node3D] = [field.bears[0], field.bears[1], field.bears[2]]
	pack[0].global_position = Vector3(-1.2, 0.0, mid - 3.0)
	pack[1].global_position = Vector3(0.0, 0.0, mid - 3.4)
	pack[2].global_position = Vector3(1.2, 0.0, mid - 3.0)
	for _i: int in 180:
		for bear: Node3D in pack:
			bear.step(1.0 / 60.0, field.bears)
	var gap: float = float(Config.BEARS["separation"]) - 0.15
	for i: int in pack.size():
		for j: int in range(i + 1, pack.size()):
			var dx: float = pack[i].global_position.x - pack[j].global_position.x
			var dz: float = pack[i].global_position.z - pack[j].global_position.z
			assert_float(sqrt(dx * dx + dz * dz)).is_greater_equal(gap)


func test_bears_do_not_respawn_on_the_hunter() -> void:
	var field: Node = await _open_field()
	var player: Node3D = field.get_parent().get_node("Player") as Node3D
	var bear: Node3D = field.bears[0]
	for _i: int in 10:
		player.global_position = field.bears[1].global_position
		field.kill_bear(bear)
		field._return_bear(bear)
		var at := Vector3(bear.global_position.x, 0.0, bear.global_position.z)
		assert_float(at.distance_to(player.global_position)).is_greater(float(Config.COMBAT["hit_radius"]))
		bear._step_climb(1.0)
