extends GdUnitTestSuite
## F1.3: camp stage 1 has ground, fence, gate and readable light.


func test_main_has_camp_stage_1_nodes() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	assert_object(main.get_node_or_null("Floor")).is_not_null()
	assert_object(main.get_node_or_null("CampEarth")).is_not_null()
	assert_object(main.get_node_or_null("Fence")).is_not_null()
	assert_object(main.get_node_or_null("Gate")).is_not_null()
	assert_object(main.get_node_or_null("Gate/GateL")).is_not_null()
	assert_object(main.get_node_or_null("Gate/GateR")).is_not_null()
	var fence: Node = main.get_node("Fence")
	assert_int(fence.get_child_count()).is_greater(8)


func test_player_starts_inside_the_north_gate() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	var player: Node3D = main.get_node("Player") as Node3D
	var start: Vector3 = Config.MAP["player_start"]
	assert_float(player.position.x).is_equal_approx(start.x, 0.01)
	assert_float(player.position.z).is_equal_approx(start.z, 0.01)


func test_world_border_hides_the_edge() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	assert_object(main.get_node_or_null("Border/Pines")).is_not_null()
	assert_object(main.get_node_or_null("Border/Rocks")).is_not_null()
	assert_object(main.get_node_or_null("Border/Hills")).is_not_null()
	assert_object(main.get_node_or_null("Border/WallN")).is_not_null()
	var pines: MultiMeshInstance3D = main.get_node("Border/Pines") as MultiMeshInstance3D
	assert_int(pines.multimesh.instance_count).is_greater(20)
	assert_int(pines.multimesh.buffer.size()).is_equal(pines.multimesh.instance_count * 12)
	# Headless Godot does not decode MultiMesh transforms; the origin lives in the buffer.
	var buf: PackedFloat32Array = pines.multimesh.buffer
	var first := Vector3(buf[3], buf[7], buf[11])
	assert_float(first.length()).is_greater(8.0)
	var south: int = 0
	for i: int in pines.multimesh.instance_count:
		if buf[i * 12 + 11] > 6.0:
			south += 1
	assert_int(south).is_equal(0)
	assert_object(main.get_node_or_null("Border/PineTrunks")).is_not_null()
	assert_object(main.get_node_or_null("Border/PineCrowns")).is_not_null()
	assert_object(main.get_node_or_null("Border/RockSnow")).is_not_null()


func test_hunter_starts_facing_the_north_gate() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	var player: Node3D = main.get_node("Player") as Node3D
	assert_float(absf(player.rotation.y)).is_equal_approx(PI, 0.01)
	assert_float(player.transform.basis.z.z).is_less(-0.9)


func test_fence_rails_block_the_yard() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	assert_object(main.get_node_or_null("Fence/BlockEast")).is_not_null()
	assert_object(main.get_node_or_null("Fence/BlockSouth")).is_not_null()
	assert_object(main.get_node_or_null("Fence/BlockWest")).is_not_null()


func test_sun_matches_snow_light_values() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	var sun: DirectionalLight3D = main.get_node("DirectionalLight3D") as DirectionalLight3D
	assert_float(sun.light_energy).is_equal_approx(0.70, 0.001)
	assert_bool(sun.shadow_enabled).is_true()


func test_the_treeline_and_the_fire_are_solid() -> void:
	var main: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	add_child(main)
	auto_free(main)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var edge: float = float(Config.MAP["clearing_half_x"])
	var from := Vector3(0.0, 1.0, -15.0)
	for to: Vector3 in [Vector3(edge + 5.0, 1.0, -15.0), Vector3(-edge - 5.0, 1.0, -15.0), Vector3(0.0, 1.0, -40.0)]:
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
		assert_bool(hit.is_empty()).is_false()
		assert_float(absf((hit["position"] as Vector3).x)).is_less_equal(edge + 0.01)
		assert_float((hit["position"] as Vector3).z).is_greater(float(Config.MAP["field_a_min_z"]) - float(Config.MAP["clearing_north"]) - 1.0)
	var fire: Vector3 = Config.MAP["fire_1"]
	var across := PhysicsRayQueryParameters3D.create(fire + Vector3(-1.5, 0.5, 0.0), fire + Vector3(0.0, 0.5, 0.0))
	assert_bool(space.intersect_ray(across).is_empty()).is_false()
