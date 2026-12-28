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


func _drive(_delta: float) -> void:
	# Skeleton: walk a seeded square so the report is not empty. Later modes hunt.
	if mode == "idle":
		_release_move()
		return
	var t: float = elapsed
	if human:
		t += rng.randf_range(0.0, 0.25)
	var phase: int = int(t / 2.0) % 4
	_release_move()
	var up: String = "move_up" if InputMap.has_action("move_up") else "ui_up"
	var right: String = "move_right" if InputMap.has_action("move_right") else "ui_right"
	var down: String = "move_down" if InputMap.has_action("move_down") else "ui_down"
	var left: String = "move_left" if InputMap.has_action("move_left") else "ui_left"
	match phase:
		0:
			Input.action_press(up, 0.85)
		1:
			Input.action_press(right, 0.85)
		2:
			Input.action_press(down, 0.85)
		_:
			Input.action_press(left, 0.85)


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
