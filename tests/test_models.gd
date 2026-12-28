extends GdUnitTestSuite
## F0.4: the generated bear imports and carries every clip.


func test_blender_pipeline_files_exist() -> void:
	assert_bool(FileAccess.file_exists("res://tools/blender/helpers.py")).is_true()
	assert_bool(FileAccess.file_exists("res://tools/blender/make_bear.py")).is_true()
	assert_bool(FileAccess.file_exists("res://assets/models/bear.glb")).is_true()


func test_bear_scene_has_animation_player_and_all_clips() -> void:
	var packed: PackedScene = load("res://assets/models/bear.glb") as PackedScene
	assert_object(packed).is_not_null()
	var bear: Node = packed.instantiate()
	auto_free(bear)
	var player: AnimationPlayer = _find_player(bear)
	assert_object(player).is_not_null()
	for clip_name: String in ["idle", "walk", "flinch", "death"]:
		assert_bool(player.has_animation(clip_name)) \
			.override_failure_message("bear is missing clip %s; has %s" % [clip_name, str(player.get_animation_list())]) \
			.is_true()
		player.play(clip_name)
		assert_str(player.current_animation).is_equal(clip_name)


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_player(child)
		if found != null:
			return found
	return null
