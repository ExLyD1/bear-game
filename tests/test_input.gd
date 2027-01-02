extends GdUnitTestSuite
## F1.1: dedicated move_* actions and a floating joystick.


func test_move_actions_exist_with_zero_deadzone() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		assert_bool(InputMap.has_action(action)) \
			.override_failure_message("missing InputMap action %s" % action) \
			.is_true()
		assert_float(InputMap.action_get_deadzone(action)).is_equal(0.0)


func test_player_reads_move_actions_not_ui_actions() -> void:
	var text: String = FileAccess.get_file_as_string("res://scenes/player/player.gd")
	assert_str(text).contains("move_left")
	assert_bool(text.contains("&\"ui_left\"")).is_false()


func test_joystick_is_dynamic_and_covers_the_lower_screen() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	auto_free(main)
	var stick: VirtualJoystick = main.get_node("HUD/Joystick") as VirtualJoystick
	assert_object(stick).is_not_null()
	assert_int(stick.joystick_mode).is_equal(VirtualJoystick.JOYSTICK_DYNAMIC)
	assert_int(stick.visibility_mode).is_equal(VirtualJoystick.VISIBILITY_WHEN_TOUCHED)
	assert_str(stick.action_left).is_equal("move_left")
	assert_str(stick.action_up).is_equal("move_up")
	assert_float(stick.joystick_size).is_equal_approx(float(Config.UI["joystick_base_px"]), 0.001)
	assert_float(stick.tip_size).is_equal_approx(float(Config.UI["joystick_knob_px"]), 0.001)
	assert_float(stick.clampzone_ratio).is_equal_approx(float(Config.UI["joystick_full_throw"]), 0.001)
	assert_float(stick.anchor_top).is_equal_approx(float(Config.UI["joystick_zone_top"]), 0.001)
