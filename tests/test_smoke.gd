extends GdUnitTestSuite
## M0 smoke test. Other agents append their own test functions to this file.
##
## Config is loaded as a script rather than through the autoload singleton so the
## suite passes headless regardless of Project Settings -> Autoload ordering.

const ConfigScript: GDScript = preload("res://src/autoload/Config.gd")
const EventsScript: GDScript = preload("res://src/autoload/Events.gd")

const SECTION_NAMES: Array[String] = [
	"PLAYER", "CAMERA", "MAP", "UI", "SNOW", "LEVELS", "BEARS", "COMBAT", "CARRY",
	"COOKING", "CUSTOMERS", "WORKERS", "PADS", "SAVE",
]


func _config_constants() -> Dictionary:
	return ConfigScript.get_script_constant_map()


func test_config_declares_all_ten_sections_as_dictionaries() -> void:
	var constants: Dictionary = _config_constants()
	for section_name: String in SECTION_NAMES:
		assert_bool(constants.has(section_name)) \
			.override_failure_message("Config is missing section %s" % section_name) \
			.is_true()
		assert_bool(constants.get(section_name) is Dictionary) \
			.override_failure_message("Config.%s is not a Dictionary" % section_name) \
			.is_true()


func test_config_m0_player_values() -> void:
	var player: Dictionary = _config_constants().get("PLAYER", {})
	assert_float(player.get("walk_speed", 0.0)).is_equal(4.5)
	assert_float(player.get("acceleration", 0.0)).is_greater(0.0)
	assert_float(player.get("deceleration", 0.0)).is_greater(0.0)
	assert_float(player.get("turn_speed", 0.0)).is_greater(0.0)


func test_config_m0_camera_values() -> void:
	var camera: Dictionary = _config_constants().get("CAMERA", {})
	assert_float(camera.get("distance_behind", 0.0)).is_greater(0.0)
	assert_float(camera.get("height", 0.0)).is_greater(0.0)
	assert_float(camera.get("pitch_deg", 0.0)).is_between(30.0, 80.0)
	assert_float(camera.get("follow_lerp_weight", 0.0)).is_greater(0.0)


func test_config_m0_carry_and_save_values() -> void:
	var carry: Dictionary = _config_constants().get("CARRY", {})
	assert_int(carry.get("start_capacity", 0)).is_equal(5)
	var save_section: Dictionary = _config_constants().get("SAVE", {})
	assert_int(save_section.get("version", 0)).is_equal(1)


func test_config_economy_sections_are_filled() -> void:
	var constants: Dictionary = _config_constants()
	for section_name: String in ["LEVELS", "BEARS", "COMBAT", "COOKING", "CUSTOMERS", "WORKERS", "PADS"]:
		var section: Dictionary = constants.get(section_name, {})
		assert_int(section.size()) \
			.override_failure_message("Config.%s should hold the section 8 numbers" % section_name) \
			.is_greater(0)


## --- Events signal bus ---------------------------------------------------
##
## Events is read as a script, not through the autoload singleton, for the same
## reason Config is: the suite must pass headless whatever the autoload order is.
## Signal name -> expected argument count, exactly the Events row of
## docs/02-architecture.md. Nothing else may be declared on the bus.

const EXPECTED_SIGNALS: Dictionary = {
	"bear_hit": 2,
	"bear_died": 1,
	"bear_spawned": 2,
	"swing_started": 0,
	"meat_spawned": 1,
	"meat_collected": 1,
	"stack_changed": 2,
	"stack_full": 0,
	"meat_deposited": 1,
	"money_changed": 1,
	"capacity_changed": 2,
	"pad_entered": 2,
	"pad_left": 1,
	"pad_purchased": 1,
	"cooked_ready": 1,
	"customer_paid": 2,
	"worker_hired": 1,
}


func _event_signal_arg_counts() -> Dictionary:
	var counts: Dictionary = {}
	for signal_info: Dictionary in EventsScript.get_script_signal_list():
		var args: Array = signal_info.get("args", [])
		counts[String(signal_info.get("name", ""))] = args.size()
	return counts


func _event_signal_arg_names(signal_name: String) -> Array[String]:
	var names: Array[String] = []
	for signal_info: Dictionary in EventsScript.get_script_signal_list():
		if String(signal_info.get("name", "")) != signal_name:
			continue
		for arg: Dictionary in signal_info.get("args", []):
			names.append(String(arg.get("name", "")))
	return names


func test_events_declares_every_architecture_signal() -> void:
	var counts: Dictionary = _event_signal_arg_counts()
	for signal_name: String in EXPECTED_SIGNALS:
		assert_bool(counts.has(signal_name)) \
			.override_failure_message("Events is missing signal %s" % signal_name) \
			.is_true()
		assert_int(counts.get(signal_name, -1)) \
			.override_failure_message("Events.%s has the wrong argument count" % signal_name) \
			.is_equal(EXPECTED_SIGNALS[signal_name])


func test_events_declares_no_extra_signals() -> void:
	var counts: Dictionary = _event_signal_arg_counts()
	assert_int(counts.size()) \
		.override_failure_message("Events declares %s, expected exactly the documented signals" % str(counts.keys())) \
		.is_equal(EXPECTED_SIGNALS.size())
	for signal_name: String in counts:
		assert_bool(EXPECTED_SIGNALS.has(signal_name)) \
			.override_failure_message("Events declares undocumented signal %s" % signal_name) \
			.is_true()


func test_events_capacity_changed_avoids_the_max_builtin_name() -> void:
	var arg_names: Array[String] = _event_signal_arg_names("capacity_changed")
	assert_array(arg_names).is_equal(["cur", "max_value"])


func test_events_instantiates_as_a_bare_node() -> void:
	var bus: Node = EventsScript.new()
	auto_free(bus)
	assert_object(bus).is_instanceof(Node)


func test_events_holds_no_state_and_no_methods() -> void:
	# Engine-generated entries (@implicit_new, _init, category rows) are filtered
	# out: only author-declared script variables and methods are the subject here.
	var fields: Array[String] = []
	for property_info: Dictionary in EventsScript.get_script_property_list():
		var usage: int = int(property_info.get("usage", 0))
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			fields.append(String(property_info.get("name", "")))
	assert_array(fields) \
		.override_failure_message("Events must be signals only — it declares fields %s" % str(fields)) \
		.is_empty()

	var methods: Array[String] = []
	for method_info: Dictionary in EventsScript.get_script_method_list():
		var method_name: String = String(method_info.get("name", ""))
		if method_name.begins_with("@") or method_name == "_init":
			continue
		methods.append(method_name)
	assert_array(methods) \
		.override_failure_message("Events must be signals only — it declares methods %s" % str(methods)) \
		.is_empty()


## --- GameState -----------------------------------------------------------
##
## Unlike the Config/Events tests above, these need the autoloads to be REGISTERED:
## GameState.gd reads `Config` and emits on `Events` as globals, so the script does
## not even parse until Project Settings -> Autoload lists Config, Events, GameState
## (in that order). The suite still instantiates the GameState *script* directly and
## frees it, so it never touches the live singleton's state.
## `state` is typed as Node and its methods are called dynamically: an autoload script
## cannot declare `class_name GameState` without colliding with the singleton name.

const GameStateScript: GDScript = preload("res://src/autoload/GameState.gd")


func _new_state() -> Node:
	var state: Node = GameStateScript.new()
	auto_free(state)
	return state


func test_gamestate_defaults_come_from_config() -> void:
	var state: Node = _new_state()
	var constants: Dictionary = _config_constants()
	assert_int(state.version).is_equal(int(constants["SAVE"]["version"]))
	assert_int(state.capacity).is_equal(int(constants["CARRY"]["start_capacity"]))
	assert_float(state.walk_speed).is_equal(float(constants["PLAYER"]["walk_speed"]))
	assert_int(state.money).is_equal(0)
	assert_int(state.cooked_stock).is_equal(0)
	assert_float(state.global_multiplier).is_equal(1.0)
	assert_int(state.last_seen_unix).is_equal(0)
	assert_array(state.owned_pads).is_empty()
	assert_dict(state.workers).is_equal({"hunter": 0, "hauler": 0})
	assert_dict(state.stats).is_equal({"bears_killed": 0, "meat_sold": 0, "playtime_sec": 0})


func test_gamestate_add_money_raises_total_and_emits_money_changed() -> void:
	var state: Node = _new_state()
	var seen: Array[int] = []
	var handler: Callable = func(value: int) -> void: seen.append(value)
	Events.money_changed.connect(handler)
	state.add_money(7)
	state.add_money(3)
	Events.money_changed.disconnect(handler)
	assert_int(state.money).is_equal(10)
	assert_array(seen).is_equal([7, 10])


func test_gamestate_add_money_ignores_non_positive_amounts() -> void:
	var state: Node = _new_state()
	var emit_count: Array[int] = [0]
	var handler: Callable = func(_value: int) -> void: emit_count[0] += 1
	Events.money_changed.connect(handler)
	state.add_money(0)
	state.add_money(-5)
	Events.money_changed.disconnect(handler)
	assert_int(state.money).is_equal(0)
	assert_int(emit_count[0]).is_equal(0)


func test_gamestate_spend_deducts_and_emits_the_new_total() -> void:
	var state: Node = _new_state()
	state.add_money(10)
	var seen: Array[int] = []
	var handler: Callable = func(value: int) -> void: seen.append(value)
	Events.money_changed.connect(handler)
	var ok: bool = state.spend(4)
	Events.money_changed.disconnect(handler)
	assert_bool(ok).is_true()
	assert_int(state.money).is_equal(6)
	assert_array(seen).is_equal([6])


func test_gamestate_spend_refuses_when_money_is_short() -> void:
	var state: Node = _new_state()
	state.add_money(10)
	var emit_count: Array[int] = [0]
	var handler: Callable = func(_value: int) -> void: emit_count[0] += 1
	Events.money_changed.connect(handler)
	var short: bool = state.spend(11)
	var non_positive: bool = state.spend(0)
	Events.money_changed.disconnect(handler)
	assert_bool(short).is_false()
	assert_bool(non_positive).is_false()
	assert_int(state.money).is_equal(10)
	assert_int(emit_count[0]).is_equal(0)


func test_gamestate_spend_allows_the_exact_balance() -> void:
	var state: Node = _new_state()
	state.add_money(10)
	assert_bool(state.spend(10)).is_true()
	assert_int(state.money).is_equal(0)


func test_gamestate_capacity_changes_validate_and_emit() -> void:
	var state: Node = _new_state()
	var start: int = state.capacity
	var seen: Array = []
	var handler: Callable = func(cur: int, max_value: int) -> void: seen.append([cur, max_value])
	Events.capacity_changed.connect(handler)
	state.add_capacity(3)
	state.set_capacity(state.capacity)   # unchanged -> no signal
	state.set_capacity(0)                # below the floor -> refused
	state.add_capacity(0)                # no-op
	Events.capacity_changed.disconnect(handler)
	assert_int(state.capacity).is_equal(start + 3)
	assert_int(seen.size()).is_equal(1)
	assert_array(seen[0]).is_equal([0, start + 3])


func test_gamestate_purchase_pad_records_each_id_once() -> void:
	var state: Node = _new_state()
	var seen: Array[String] = []
	var handler: Callable = func(id: String) -> void: seen.append(id)
	Events.pad_purchased.connect(handler)
	var first: bool = state.purchase_pad("campfire")
	var duplicate: bool = state.purchase_pad("campfire")
	var empty: bool = state.purchase_pad("")
	Events.pad_purchased.disconnect(handler)
	assert_bool(first).is_true()
	assert_bool(duplicate).is_false()
	assert_bool(empty).is_false()
	assert_array(state.owned_pads).is_equal(["campfire"])
	assert_array(seen).is_equal(["campfire"])


func test_gamestate_purchase_pad_does_not_charge_money() -> void:
	var state: Node = _new_state()
	state.add_money(10)
	state.purchase_pad("campfire")
	assert_int(state.money).is_equal(10)


func test_gamestate_add_worker_validates_the_kind() -> void:
	var state: Node = _new_state()
	var seen: Array[String] = []
	var handler: Callable = func(kind: String) -> void: seen.append(kind)
	Events.worker_hired.connect(handler)
	var hunter: bool = state.add_worker("hunter")
	var unknown: bool = state.add_worker("chef")
	Events.worker_hired.disconnect(handler)
	assert_bool(hunter).is_true()
	assert_bool(unknown).is_false()
	assert_dict(state.workers).is_equal({"hunter": 1, "hauler": 0})
	assert_array(seen).is_equal(["hunter"])


func test_gamestate_to_dict_declares_every_save_model_field() -> void:
	var state: Node = _new_state()
	var keys: Array = state.to_dict().keys()
	keys.sort()
	var expected: Array = [
		"capacity", "cooked_stock", "global_multiplier", "last_seen_unix", "money",
		"owned_pads", "stats", "version", "walk_speed", "workers",
	]
	expected.sort()
	assert_array(keys).is_equal(expected)


func test_gamestate_round_trips_every_field_through_json() -> void:
	var saved: Dictionary = {
		"version": 1,
		"money": 1234,
		"capacity": 9,
		"walk_speed": 6.25,
		"owned_pads": ["campfire", "counter"],
		"workers": {"hunter": 2, "hauler": 3},
		"cooked_stock": 17,
		"global_multiplier": 1.5,
		"last_seen_unix": 1757635200,
		"stats": {"bears_killed": 40, "meat_sold": 25, "playtime_sec": 600},
	}
	# Through a real JSON encode/decode, because that is what SaveManager will do in
	# M6 and JSON hands every number back as a float.
	var parsed: Variant = JSON.parse_string(JSON.stringify(saved))
	assert_bool(parsed is Dictionary).is_true()

	var state: Node = _new_state()
	state.from_dict(parsed as Dictionary)

	assert_int(state.version).is_equal(1)
	assert_int(state.money).is_equal(1234)
	assert_int(state.capacity).is_equal(9)
	assert_float(state.walk_speed).is_equal(6.25)
	assert_array(state.owned_pads).is_equal(["campfire", "counter"])
	assert_dict(state.workers).is_equal({"hunter": 2, "hauler": 3})
	assert_int(state.cooked_stock).is_equal(17)
	assert_float(state.global_multiplier).is_equal(1.5)
	assert_int(state.last_seen_unix).is_equal(1757635200)
	assert_dict(state.stats).is_equal({"bears_killed": 40, "meat_sold": 25, "playtime_sec": 600})
	assert_dict(state.to_dict()).is_equal(saved)


func test_gamestate_to_dict_copies_nested_containers() -> void:
	var state: Node = _new_state()
	state.purchase_pad("campfire")
	state.add_worker("hauler")
	var snapshot: Dictionary = state.to_dict()
	(snapshot["owned_pads"] as Array).append("counter")
	(snapshot["workers"] as Dictionary)["hauler"] = 99
	assert_array(state.owned_pads).is_equal(["campfire"])
	assert_dict(state.workers).is_equal({"hunter": 0, "hauler": 1})


func test_gamestate_from_dict_falls_back_to_defaults_on_a_broken_save() -> void:
	var constants: Dictionary = _config_constants()
	var state: Node = _new_state()
	state.from_dict({"money": -50, "capacity": 0, "owned_pads": "not-an-array"})
	assert_int(state.money).is_equal(0)
	assert_int(state.capacity).is_equal(1)   # clamped to MIN_CAPACITY, not to the Config default
	assert_int(state.version).is_equal(int(constants["SAVE"]["version"]))
	assert_float(state.walk_speed).is_equal(float(constants["PLAYER"]["walk_speed"]))
	assert_array(state.owned_pads).is_empty()
	assert_dict(state.workers).is_equal({"hunter": 0, "hauler": 0})
	assert_dict(state.stats).is_equal({"bears_killed": 0, "meat_sold": 0, "playtime_sec": 0})


func test_gamestate_from_dict_emits_the_full_state() -> void:
	var state: Node = _new_state()
	var money_seen: Array[int] = []
	var capacity_seen: Array = []
	var on_money: Callable = func(value: int) -> void: money_seen.append(value)
	var on_capacity: Callable = func(cur: int, max_value: int) -> void: capacity_seen.append([cur, max_value])
	Events.money_changed.connect(on_money)
	Events.capacity_changed.connect(on_capacity)
	state.from_dict({"money": 42, "capacity": 8})
	Events.money_changed.disconnect(on_money)
	Events.capacity_changed.disconnect(on_capacity)
	assert_array(money_seen).is_equal([42])
	assert_int(capacity_seen.size()).is_equal(1)
	assert_array(capacity_seen[0]).is_equal([0, 8])


func test_gamestate_reset_to_defaults_restores_config_values() -> void:
	var constants: Dictionary = _config_constants()
	var state: Node = _new_state()
	state.add_money(500)
	state.add_capacity(4)
	state.purchase_pad("campfire")
	state.add_worker("hunter")
	state.reset_to_defaults()
	assert_int(state.money).is_equal(0)
	assert_int(state.capacity).is_equal(int(constants["CARRY"]["start_capacity"]))
	assert_float(state.walk_speed).is_equal(float(constants["PLAYER"]["walk_speed"]))
	assert_array(state.owned_pads).is_empty()
	assert_dict(state.workers).is_equal({"hunter": 0, "hauler": 0})


## --- SaveManager (M0 stub) -----------------------------------------------
##
## SaveManager is a stub this milestone: the only honest assertions are that the API
## M6 will fill in already exists with the right names and arity, and that calling it
## changes nothing. These tests must NOT be read as evidence that saving works.
## The script is instantiated directly (auto_free'd), never the live singleton.

const SaveManagerScript: GDScript = preload("res://src/autoload/SaveManager.gd")

## Method name -> declared argument count. `load` is absent on purpose: it is a GDScript
## global function, so the loader is named load_game().
const EXPECTED_SAVE_METHODS: Dictionary = {
	"load_game": 0,
	"save_now": 0,
	"_notification": 1,
}


func _save_manager() -> Node:
	var manager: Node = SaveManagerScript.new()
	auto_free(manager)
	return manager


func _save_manager_method_arg_counts() -> Dictionary:
	var counts: Dictionary = {}
	for method_info: Dictionary in SaveManagerScript.get_script_method_list():
		var method_name: String = String(method_info.get("name", ""))
		if method_name.begins_with("@") or method_name == "_init":
			continue
		counts[method_name] = (method_info.get("args", []) as Array).size()
	return counts


func test_savemanager_declares_the_m6_api_surface() -> void:
	var counts: Dictionary = _save_manager_method_arg_counts()
	for method_name: String in EXPECTED_SAVE_METHODS:
		assert_bool(counts.has(method_name)) \
			.override_failure_message("SaveManager is missing %s()" % method_name) \
			.is_true()
		assert_int(counts.get(method_name, -1)) \
			.override_failure_message("SaveManager.%s() has the wrong argument count" % method_name) \
			.is_equal(EXPECTED_SAVE_METHODS[method_name])
	assert_bool(counts.has("load")) \
		.override_failure_message("SaveManager must not declare load() — it shadows the GDScript global") \
		.is_false()


func test_savemanager_is_a_bare_node_with_no_state() -> void:
	var manager: Node = _save_manager()
	assert_object(manager).is_instanceof(Node)
	var fields: Array[String] = []
	for property_info: Dictionary in SaveManagerScript.get_script_property_list():
		if int(property_info.get("usage", 0)) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			fields.append(String(property_info.get("name", "")))
	assert_array(fields) \
		.override_failure_message("The M0 stub must hold no state — it declares fields %s" % str(fields)) \
		.is_empty()


func test_savemanager_save_path_matches_the_architecture_doc() -> void:
	var constants: Dictionary = SaveManagerScript.get_script_constant_map()
	assert_str(String(constants.get("SAVE_PATH", ""))).is_equal("user://save.json")


func test_savemanager_stub_calls_report_no_save_and_touch_no_file() -> void:
	var manager: Node = _save_manager()
	var path: String = String(SaveManagerScript.get_script_constant_map().get("SAVE_PATH", ""))
	var existed_before: bool = FileAccess.file_exists(path)
	assert_bool(manager.load_game()).is_false()
	assert_bool(manager.save_now()).is_false()
	assert_bool(FileAccess.file_exists(path)) \
		.override_failure_message("The M0 stub must not create or delete %s" % path) \
		.is_equal(existed_before)


func test_savemanager_stub_calls_do_not_mutate_gamestate() -> void:
	var manager: Node = _save_manager()
	var before: Dictionary = GameState.to_dict()
	manager.load_game()
	manager.save_now()
	manager.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_dict(GameState.to_dict()).is_equal(before)
