extends SceneTree
## Playtest bot. Presses movement actions only. Never calls game functions to progress.
##   godot --headless --path . --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1
## SPEC.md 16.2. Modes: smoke, full, soak, chaos, idle. F0.5 ships the skeleton.

const DEFAULT_MINUTES: Dictionary = {
	"smoke": 3.0,
	"full": 110.0,
	"soak": 30.0,
	"chaos": 8.0,
	"idle": 5.0,
}

var mode: String = "smoke"
var seed_value: int = 1
var minutes: float = 3.0
var out_path: String = "res://reports/bot/smoke.json"
var human: bool = false

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var elapsed: float = 0.0
var script_errors: int = 0
var stuck_events: int = 0
var first_kill_s: float = -1.0
var first_purchase_s: float = -1.0
var trip_samples: Array[float] = []
var last_progress_s: float = 0.0
var last_pos: Vector3 = Vector3.ZERO
var purchases: Array = []
var income_per_minute: Array = []
var node_samples: Array = []
var slowest_frame_ms: float = 0.0
var started: bool = false
var finished: bool = false
var player: CharacterBody3D = null
var error_logger: BotErrorLogger = null


class BotErrorLogger extends Logger:
	var owner_bot: SceneTree
	func _log_error(
		_function: String,
		_file: String,
		_line: int,
		_code: String,
		_rationale: String,
		_editor_notify: bool,
		error_type: int,
		_script_backtraces: Array
	) -> void:
		if owner_bot != null and (error_type == ERROR_TYPE_ERROR or error_type == ERROR_TYPE_SCRIPT):
			owner_bot.set("script_errors", int(owner_bot.get("script_errors")) + 1)


func _init() -> void:
	_parse_args()
	rng.seed = seed_value
	call_deferred("_boot")


func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() != 2:
			continue
		var key: String = parts[0]
		var value: String = parts[1]
		match key:
			"mode":
				mode = value
			"seed":
				seed_value = int(value)
			"minutes":
				minutes = float(value)
			"out":
				out_path = value
			"human":
				human = value == "1" or value == "true"
	if minutes <= 0.0:
		minutes = float(DEFAULT_MINUTES.get(mode, 3.0))
	if out_path == "res://reports/bot/smoke.json" and mode != "smoke":
		out_path = "res://reports/bot/%s_%d.json" % [mode, seed_value]


func _boot() -> void:
	await process_frame
	error_logger = BotErrorLogger.new()
	error_logger.owner_bot = self
	OS.add_logger(error_logger)

	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	if main_scene == null:
		push_error("run_bot.gd: main.tscn failed to load")
		_write_report()
		quit(2)
		return
	var main: Node = main_scene.instantiate()
	root.add_child(main)
	player = main.get_node_or_null("Player") as CharacterBody3D
	if player != null:
		last_pos = player.global_position
	var events: Node = root.get_node_or_null("Events")
	if events != null:
		events.bear_died.connect(_on_bear_died)
	started = true
	print("bot start mode=%s seed=%d minutes=%.2f" % [mode, seed_value, minutes])


func _process(delta: float) -> bool:
	if not started or finished:
		return false
	elapsed += delta
	var frame_ms: float = delta * 1000.0
	if frame_ms > slowest_frame_ms:
		slowest_frame_ms = frame_ms
	_drive(delta)
	_watch_progress()
	if elapsed >= minutes * 60.0:
		_finish()
	return false


func _on_bear_died(_pos: Vector3) -> void:
	if first_kill_s < 0.0:
		first_kill_s = elapsed
	last_progress_s = elapsed
	_last_kill_s = elapsed


func _drive(_delta: float) -> void:
	if mode == "idle":
		_release_move()
		return
	if mode == "smoke" or mode == "full":
		_play_core()
		return
	var t: float = elapsed
	if human:
		t += rng.randf_range(0.0, 0.25)
	var phase: int = int(t / 2.0) % 4
	_release_move()
	var up: String = "move_up"
	var right: String = "move_right"
	var down: String = "move_down"
	var left: String = "move_left"
	match phase:
		0:
			Input.action_press(up, 0.85)
		1:
			Input.action_press(right, 0.85)
		2:
			Input.action_press(down, 0.85)
		_:
			Input.action_press(left, 0.85)


var _trip_started_s: float = -1.0
var _was_carrying: bool = false
var _last_kill_s: float = -10.0


func _play_core() -> void:
	if player == null:
		_hunt()
		return
	var carry: Node = player.get_parent().get_node_or_null("Carry")
	var carried: int = 0
	var capacity: int = 5
	if carry != null:
		carried = int(carry.get("carried"))
	var state: Node = root.get_node_or_null("GameState")
	if state != null:
		capacity = int(state.get("capacity"))
	var drop: Vector3 = Vector3(0.0, 0.0, 0.0)
	if carried == 0 and player.global_position.distance_to(drop) > 1.6 and _trip_started_s < 0.0:
		_trip_started_s = elapsed
	if carried > 0:
		_was_carrying = true
		if _trip_started_s < 0.0:
			_trip_started_s = elapsed
	if carried > 0 and player.global_position.distance_to(drop) <= 1.5:
		_release_move()
		return
	if carried >= capacity:
		_walk_to(_through_gate(drop))
		if carried == 0 and _was_carrying and _trip_started_s >= 0.0:
			trip_samples.append(elapsed - _trip_started_s)
			_trip_started_s = -1.0
			_was_carrying = false
		return
	if carried == 0 and _was_carrying and _trip_started_s >= 0.0 and player.global_position.distance_to(Vector3(0.0, 0.0, 0.0)) < 1.6:
		trip_samples.append(elapsed - _trip_started_s)
		_trip_started_s = -1.0
		_was_carrying = false
	var meat: Vector3 = _nearest_meat()
	if meat.y > -100.0 and player.global_position.distance_to(meat) < float(Config.CARRY["seek_meat"]):
		# Stay on the meat until the magnet takes it. A nearby steak beats the next bear.
		var meat_d: float = Vector2(meat.x - player.global_position.x, meat.z - player.global_position.z).length()
		if meat_d < float(Config.CARRY["magnet"]) * 0.9:
			_release_move()
			return
		_walk_to(_through_gate(meat))
		return
	_hunt()


func _nearest_bear_distance() -> float:
	var field: Node = player.get_parent().get_node_or_null("BearField")
	if field == null:
		return 9999.0
	var best: float = 9999.0
	for bear: Node3D in field.bears:
		if bear.alive:
			best = minf(best, player.global_position.distance_to(bear.global_position))
	return best


func _through_gate(target: Vector3) -> Vector3:
	if player == null:
		return target
	var here_north: bool = player.global_position.z < -5.6
	var goal_north: bool = target.z < -5.6
	if here_north == goal_north:
		return target
	if absf(player.global_position.x) > 1.4:
		return Vector3(0.0, 0.0, -5.2)
	return target


func _nearest_meat_distance() -> float:
	var meat: Vector3 = _nearest_meat()
	if meat.y < -100.0 or player == null:
		return 9999.0
	return player.global_position.distance_to(meat)


func _nearest_meat() -> Vector3:
	var pool: Node = player.get_parent().get_node_or_null("MeatPool")
	if pool == null:
		return Vector3(0.0, -999.0, 0.0)
	var best: Vector3 = Vector3(0.0, -999.0, 0.0)
	var best_d: float = 9999.0
	for piece: Node3D in pool.pieces:
		if not piece.visible:
			continue
		var dist: float = player.global_position.distance_to(piece.global_position)
		if dist < best_d:
			best_d = dist
			best = piece.global_position
	return best


func _walk_to(target: Vector3) -> void:
	_release_move()
	_steer(target - player.global_position)


## Analog stick input, like a thumb, so the hunter walks straight lines.
func _steer(delta_pos: Vector3) -> void:
	var dir := Vector2(delta_pos.x, delta_pos.z)
	if dir.length() < 0.15:
		return
	dir = dir.normalized()
	if absf(dir.x) > 0.01:
		Input.action_press("move_right" if dir.x > 0.0 else "move_left", absf(dir.x))
	if absf(dir.y) > 0.01:
		Input.action_press("move_down" if dir.y > 0.0 else "move_up", absf(dir.y))


func _hunt() -> void:
	_release_move()
	if player == null:
		return
	var field: Node = player.get_parent().get_node_or_null("BearField")
	if field == null:
		return
	var best: Node3D = null
	var best_d: float = 9999.0
	for bear: Node3D in field.bears:
		if not bear.alive:
			continue
		var dist: float = player.global_position.distance_to(bear.global_position)
		if dist < best_d:
			best_d = dist
			best = bear
	if best == null:
		return
	# Stand beside the bear so the strike stays clear of the hood.
	var in_field: bool = player.global_position.z <= float(Config.MAP["field_a_max_z"]) - 0.6
	var side: float = -1.0 if player.global_position.x <= best.global_position.x else 1.0
	var stand: Vector3 = best.global_position + Vector3(side * float(Config.BEARS["approach_stop"]), 0.0, 0.55)
	stand.x = clampf(stand.x, float(Config.MAP["field_a_min_x"]) + 0.4, float(Config.MAP["field_a_max_x"]) - 0.4)
	stand.z = clampf(stand.z, float(Config.MAP["field_a_min_z"]) + 0.4, float(Config.MAP["field_a_max_z"]) - 0.4)
	var stand_d: float = player.global_position.distance_to(stand)
	if in_field and best_d <= float(Config.COMBAT["start_range"]) and stand_d < 0.55:
		return
	# Walk to the flank, not the bear's centre. A bear on the south edge otherwise holds the hunter outside the field.
	var goal: Vector3 = _through_gate(stand)
	var delta_pos: Vector3 = goal - player.global_position
	if human:
		delta_pos = delta_pos.rotated(Vector3.UP, deg_to_rad(rng.randf_range(-15.0, 15.0)))
	_steer(delta_pos)


func _release_move() -> void:
	for action: String in ["ui_up", "ui_down", "ui_left", "ui_right", "move_up", "move_down", "move_left", "move_right"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func _watch_progress() -> void:
	if player == null:
		return
	var pos: Vector3 = player.global_position
	if pos.distance_to(last_pos) > 0.15:
		last_pos = pos
		last_progress_s = elapsed
	elif _nearest_bear_distance() <= float(Config.COMBAT["start_range"]) or pos.distance_to(Vector3(0.0, 0.0, 0.0)) <= 1.5:
		last_progress_s = elapsed
	elif _nearest_meat_distance() <= 2.2:
		last_progress_s = elapsed
	elif elapsed - last_progress_s >= 10.0:
		stuck_events += 1
		last_progress_s = elapsed
	if int(elapsed) % 60 == 0:
		node_samples.append({"t": elapsed, "nodes": _count_nodes(root)})


func _count_nodes(node: Node) -> int:
	var n: int = 1
	for child: Node in node.get_children():
		n += _count_nodes(child)
	return n


func _finish() -> void:
	finished = true
	_release_move()
	_write_report()
	quit(0 if script_errors == 0 else 3)


func _median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var copy: Array[float] = values.duplicate()
	copy.sort()
	return copy[copy.size() / 2]


func _write_report() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(out_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var trip_median: float = _median(trip_samples)
	# Gate keys must be numbers. Unreached events use a large sentinel the later
	# gameplay bot will replace with real times.
	var report: Dictionary = {
		"mode": mode,
		"seed": seed_value,
		"minutes": minutes,
		"first_kill_s": first_kill_s if first_kill_s >= 0.0 else 9999.0,
		"first_purchase_s": first_purchase_s if first_purchase_s >= 0.0 else 9999.0,
		"trip_median_s": trip_median if trip_median > 0.0 else 0.0,
		"longest_purchase_gap_s": 0.0,
		"all_pads_minutes": 0.0,
		"stuck_events": stuck_events,
		"script_errors": script_errors,
		"purchases": purchases,
		"income_per_minute": income_per_minute,
		"node_count": _count_nodes(root),
		"slowest_frame_ms": slowest_frame_ms,
		"elapsed_s": elapsed,
	}
	var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		push_error("run_bot.gd: cannot write %s" % out_path)
		return
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("bot wrote ", out_path)
