extends GdUnitTestSuite
## F2.1: Config economy tables stay equal to tools/econ_sim.py.


func test_levels_and_pad_costs_match_the_economy_model() -> void:
	var output: Array = []
	var code: int = OS.execute("python3", ["tools/econ_sim.py", "--tables"], output, true)
	assert_int(code).is_equal(0)
	var text: String = ""
	for line: Variant in output:
		text += str(line)
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	var tables: Dictionary = parsed
	_assert_same_numbers(Config.LEVELS["capacity"], tables["capacity"])
	_assert_same_numbers(Config.LEVELS["damage"], tables["damage"])
	_assert_same_numbers(Config.LEVELS["speed"], tables["speed"])
	_assert_same_numbers(Config.LEVELS["price"], tables["price"])
	_assert_same_numbers(Config.LEVELS["cook_seconds"], tables["cook_seconds"])
	var pads: Array = tables["pads"]
	var order: Array = Config.PADS["order"]
	assert_int(pads.size()).is_equal(order.size())
	for i: int in pads.size():
		var row: Dictionary = pads[i]
		assert_str(str(order[i])).is_equal(str(row["id"]))
		assert_int(int(Config.PADS["cost"][order[i]])).is_equal(int(row["cost"]))


func _assert_same_numbers(got: Array, expected: Array) -> void:
	assert_int(got.size()).is_equal(expected.size())
	for i: int in expected.size():
		assert_float(float(got[i])).is_equal_approx(float(expected[i]), 0.0001)
