extends GdUnitTestSuite
## F0.6: screenshot tool and statistics writer exist.


func test_shot_tools_exist() -> void:
	assert_bool(FileAccess.file_exists("res://tools/shots/take_shots.gd")).is_true()
	assert_bool(FileAccess.file_exists("res://tools/shots/stats.py")).is_true()
	assert_bool(FileAccess.file_exists("res://tools/shots/take_shots.sh")).is_true()
	var stats: String = FileAccess.get_file_as_string("res://tools/shots/stats.py")
	assert_str(stats).contains("clipped")
	assert_str(stats).contains("dark")
	assert_str(stats).contains("colors")
	var shots: String = FileAccess.get_file_as_string("res://tools/shots/take_shots.gd")
	assert_str(shots).contains("1080")
	assert_str(shots).contains("sheet")
	assert_str(shots).contains("north_forest")
	assert_str(shots).contains("move_up")
