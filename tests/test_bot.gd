extends GdUnitTestSuite
## F0.5: bot skeleton exists and the smoke command is documented in the script.


func test_bot_script_exists_and_declares_report_keys() -> void:
	assert_bool(FileAccess.file_exists("res://tools/bot/run_bot.gd")).is_true()
	var text: String = FileAccess.get_file_as_string("res://tools/bot/run_bot.gd")
	for key: String in [
		"first_kill_s", "first_purchase_s", "trip_median_s", "longest_purchase_gap_s",
		"all_pads_minutes", "stuck_events", "script_errors",
	]:
		assert_str(text).contains(key)
	assert_str(text).contains("mode=smoke")
	assert_str(text).contains("_hunt")
	assert_str(text).contains("bear_died")
	assert_bool(text.contains("Engine.time_scale")).is_false()


func test_bot_uses_seeded_rng() -> void:
	var text: String = FileAccess.get_file_as_string("res://tools/bot/run_bot.gd")
	assert_str(text).contains("RandomNumberGenerator")
	assert_str(text).contains("rng.seed")
