extends GdUnitTestSuite
## F1.2: hunter model replaces the capsule and carries every clip.


func test_hunter_glb_has_all_clips() -> void:
	assert_bool(FileAccess.file_exists("res://assets/models/hunter.glb")).is_true()
	var packed: PackedScene = load("res://assets/models/hunter.glb") as PackedScene
	assert_object(packed).is_not_null()
	var hunter: Node = packed.instantiate()
	auto_free(hunter)
	var player: AnimationPlayer = _find_player(hunter)
	assert_object(player).is_not_null()
	for clip_name: String in ["idle", "run", "swing", "carry_idle", "carry_run", "hire_wave"]:
		assert_bool(player.has_animation(clip_name)) \
			.override_failure_message("hunter missing %s; has %s" % [clip_name, str(player.get_animation_list())]) \
			.is_true()


func test_carrying_uses_the_carry_clips() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var player: Node = main.get_node("Player")
	Events.stack_changed.emit(2, 5)
	player.call("_update_locomotion_clip")
	assert_bool(bool(player.get("carrying"))).is_true()
	var anim: AnimationPlayer = _find_player(player.get_node("Hunter"))
	assert_object(anim).is_not_null()
	assert_str(anim.current_animation).is_equal("carry_idle")


func test_hunter_visual_scale_matches_config() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	add_child(main)
	auto_free(main)
	await get_tree().process_frame
	var hunter: Node3D = main.get_node("Player/Hunter") as Node3D
	var visual: float = float(Config.PLAYER["visual_scale"])
	assert_float(hunter.scale.x).is_equal_approx(visual, 0.001)
	assert_float(hunter.scale.y).is_equal_approx(visual, 0.001)


func test_player_scene_uses_hunter_not_capsule_mesh() -> void:
	var packed: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	var player: Node = packed.instantiate()
	auto_free(player)
	assert_object(player.get_node_or_null("Hunter")).is_not_null()
	assert_object(player.get_node_or_null("MeshInstance3D")).is_null()
	var text: String = FileAccess.get_file_as_string("res://scenes/player/player.tscn")
	assert_bool(text.contains("CapsuleMesh")).is_false()


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_player(child)
		if found != null:
			return found
	return null


func test_locomotion_clips_keep_looping() -> void:
	var packed: PackedScene = load("res://scenes/player/player.tscn") as PackedScene
	var player: CharacterBody3D = packed.instantiate() as CharacterBody3D
	add_child(player)
	auto_free(player)
	var anim: AnimationPlayer = _find_player(player.get_node("Hunter"))
	for clip_name: String in ["idle", "run", "carry_idle", "carry_run"]:
		assert_int(anim.get_animation(clip_name).loop_mode).is_equal(Animation.LOOP_LINEAR)
	assert_int(anim.get_animation("swing").loop_mode).is_equal(Animation.LOOP_NONE)
	player.velocity = Vector3(0.0, 0.0, 4.5)
	player.call("_update_locomotion_clip")
	anim.advance(3.0)
	assert_bool(anim.is_playing()).is_true()
