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
