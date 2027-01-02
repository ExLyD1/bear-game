extends Node3D
## Magnet pickup, the carry count and the swaying tower. SPEC 6.5 and 11.

const Words := preload("res://src/ui/strings.gd")
const Steak := preload("res://src/systems/steak.gd")

@export var player_path: NodePath = NodePath("../Player")
@export var pool_path: NodePath = NodePath("../MeatPool")

var carried: int = 0

var _player: Node3D = null
var _pool: Node = null
var _tag: Label3D = null
var _bob: float = 0.0
var _shown_count: int = -1
var _shown_capacity: int = -1
var _stack: Array[Node3D] = []
var _yaw := PackedFloat32Array()
var _lean: Vector3 = Vector3.ZERO
var _lean_vel: Vector3 = Vector3.ZERO
var _piece_lean: PackedVector3Array = PackedVector3Array()
var _piece_vel: PackedVector3Array = PackedVector3Array()
var _prev_pos: Vector3 = Vector3.ZERO
var _base: Vector3 = Vector3.ZERO
var _squash: float = 0.0
var _tag_lift: float = 0.0
var _screen_up: Vector3 = Vector3.UP
var _color: Color = Color.WHITE
var _full_color: Color = Color.WHITE


func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_pool = get_node_or_null(pool_path)
	_screen_up = Vector3.UP.rotated(Vector3.RIGHT, -deg_to_rad(float(Config.CAMERA["pitch_deg"])))
	_color = Color(str(Config.CARRY["tag_color"]))
	_full_color = Color(str(Config.CARRY["tag_full_color"]))
	_tag = Label3D.new()
	_tag.name = "CarryTag"
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = int(Config.CARRY["tag_font"])
	_tag.outline_size = int(Config.CARRY["tag_outline"])
	_tag.pixel_size = float(Config.CARRY["tag_pixel"])
	_tag.modulate = _color
	_tag.outline_modulate = Color(str(Config.CARRY["tag_outline_color"]))
	_tag.no_depth_test = true
	_tag.render_priority = 10
	_tag.outline_render_priority = 9
	_tag.visible = false
	add_child(_tag)
	_build_stack()
	if _player != null:
		_prev_pos = _player.global_position
		_base = _shelf()
	Events.capacity_changed.connect(_on_capacity_changed)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if _player == null or _pool == null:
		return
	_bob += delta * float(Config.CARRY["tag_bob_speed"])
	_base = _shelf()
	_pool.set("flight_target", stack_top())
	# Count landings before starting more flights. A landing clears the flying
	# flag in the same step, so the other order would open a slot too early.
	var arrived: int = int(_pool.call("take_arrivals"))
	if arrived > 0:
		carried += arrived
		Events.meat_collected.emit(carried)
		Events.stack_changed.emit(carried, GameState.capacity)
		_squash = float(Config.CARRY["stack_squash_time"])
		if carried >= GameState.capacity:
			Events.stack_full.emit()
	var room: int = GameState.capacity - carried - int(_pool.call("flying_count"))
	_pool.call("begin_pickups", _player.global_position, maxi(room, 0))
	_update_stack(delta)
	_update_tag(delta)


## World position where the next piece lands.
func stack_top() -> Vector3:
	return _slot(_drawn_count())


## World position of the steak a pour lifts off the tower.
func pour_from() -> Vector3:
	return _slot(maxi(_drawn_count() - 1, 0))


func _shelf() -> Vector3:
	if _player.has_method("shelf_position"):
		return _player.call("shelf_position")
	return _player.global_transform * Vector3(0.0, float(Config.CARRY["stack_base"]), -float(Config.CARRY["stack_back"]))


func _update_tag(delta: float) -> void:
	_tag.visible = carried > 0
	if carried != _shown_count or GameState.capacity != _shown_capacity:
		_shown_count = carried
		_shown_capacity = GameState.capacity
		var full: bool = carried >= GameState.capacity
		_tag.text = Words.FULL if full else "%d/%d" % [carried, GameState.capacity]
		_tag.modulate = _full_color if full else _color
	if not _tag.visible:
		_tag_lift = 0.0
		return
	# Offset along the screen's up axis, so the gap looks the same on any tower.
	var at: Vector3 = stack_top()
	var lowest: float = _player.global_position.y + float(Config.CARRY["tag_height"])
	at += _screen_up * float(Config.CARRY["tag_gap"]) + Vector3(float(Config.CARRY["tag_side"]), 0.0, 0.0)
	at.y = maxf(at.y, lowest)
	var lift: float = at.y - _player.global_position.y
	_tag_lift = lift if lift > _tag_lift else lerpf(_tag_lift, lift, minf(delta * float(Config.CARRY["tag_fall"]), 1.0))
	at.y = _player.global_position.y + _tag_lift
	_tag.global_position = at + _screen_up * sin(_bob) * float(Config.CARRY["tag_bob"])


func take_one() -> bool:
	if carried <= 0:
		return false
	carried -= 1
	Events.stack_changed.emit(carried, GameState.capacity)
	return true


func settle_stack() -> void:
	_lean = Vector3.ZERO
	_lean_vel = Vector3.ZERO
	for i: int in _piece_lean.size():
		_piece_lean[i] = Vector3.ZERO
		_piece_vel[i] = Vector3.ZERO
	if _player != null:
		_prev_pos = _player.global_position
		_base = _shelf()


func visible_stack_count() -> int:
	var n: int = 0
	for piece: Node3D in _stack:
		if piece.visible:
			n += 1
	return n


func _build_stack() -> void:
	if Steak.mesh() == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 3303
	var turn: float = float(Config.CARRY["stack_yaw"])
	var meat_scale: float = float(Config.CARRY["stack_scale"])
	for i: int in int(Config.CARRY["stack_drawn"]):
		var piece: MeshInstance3D = Steak.make("Stack_%d" % i, meat_scale)
		add_child(piece)
		_set_shown(piece, false)
		_stack.append(piece)
		_yaw.append(0.0 if i == 0 else rng.randf_range(-turn, turn))
		_piece_lean.append(Vector3.ZERO)
		_piece_vel.append(Vector3.ZERO)


## Each piece springs toward the lean. Higher pieces are softer, so the tower curves instead of tipping as one pole.
func _lag_pieces(delta: float) -> void:
	var spring: float = float(Config.CARRY["stack_spring"])
	var damp: float = float(Config.CARRY["stack_damp"])
	var lag: float = float(Config.CARRY["stack_piece_lag"])
	for i: int in _piece_lean.size():
		var follow: float = spring / (1.0 + float(i) * lag)
		_piece_vel[i] += ((_lean - _piece_lean[i]) * follow - _piece_vel[i] * damp) * delta
		_piece_lean[i] += _piece_vel[i] * delta


func _drawn_count() -> int:
	return clampi(carried, 0, int(Config.CARRY["stack_drawn"]))


func _growth() -> float:
	var from: float = float(Config.CARRY["stack_tall_from"])
	var levels: Array = Config.LEVELS["capacity"]
	var most: float = float(levels[levels.size() - 1])
	return clampf((float(carried) - from) / (most - from), 0.0, 1.0)


func _gap(i: int = 0) -> float:
	var gap: float = float(Config.CARRY["stack_piece_h"]) * lerpf(1.0, float(Config.CARRY["stack_tall_max"]), _growth())
	if i >= int(Config.CARRY["stack_chunky"]):
		gap *= float(Config.CARRY["stack_thin"])
	if _squash > 0.0:
		gap *= lerpf(1.0, float(Config.CARRY["stack_squash"]), _squash / float(Config.CARRY["stack_squash_time"]))
	return gap


func _height(i: int) -> float:
	var low: int = mini(i, int(Config.CARRY["stack_chunky"]))
	return float(low) * _gap(0) + float(i - low) * _gap(int(Config.CARRY["stack_chunky"]))


## The first piece never leaves the shelf; each one above bends a little further.
func _slot(i: int) -> Vector3:
	var height: float = _height(i)
	var bend: float = height * (0.5 + 0.5 * float(i) / float(maxi(_drawn_count(), 1)))
	var side := Vector3.ZERO
	if _player != null:
		side = _player.global_transform.basis.x * float(Config.CARRY["stack_side"])
	var lag: Vector3 = _lean
	if i >= 0 and i < _piece_lean.size():
		lag = _piece_lean[i]
	return _base + lag * bend + Vector3(0.0, height, 0.0) + side


func _update_stack(delta: float) -> void:
	if delta <= 0.0:
		return
	var vel: Vector3 = (_player.global_position - _prev_pos) / delta
	_prev_pos = _player.global_position
	vel.y = 0.0
	vel = vel.limit_length(float(GameState.walk_speed))
	var target: Vector3 = -vel * float(Config.CARRY["stack_lean"])
	target = target.limit_length(float(Config.CARRY["stack_max_lean"]) * 0.7 / maxf(_height(_drawn_count()), 1.0))
	_lean_vel += ((target - _lean) * float(Config.CARRY["stack_spring"]) - _lean_vel * float(Config.CARRY["stack_damp"])) * delta
	_lean += _lean_vel * delta
	_lag_pieces(delta)
	var drawn: int = _drawn_count()
	var tall: float = _height(drawn)
	var limit: float = float(Config.CARRY["stack_max_lean"]) / maxf(tall, 1.0)
	if _lean.length() > limit:
		_lean = _lean.limit_length(limit)
		_lean_vel *= 0.5
	_squash = maxf(_squash - delta, 0.0)
	var base_scale: float = float(Config.CARRY["stack_scale"])
	var width: float = base_scale * lerpf(1.0, float(Config.CARRY["stack_wide_max"]), _growth())
	var facing: float = _player.rotation.y
	for i: int in _stack.size():
		var piece: Node3D = _stack[i]
		var show: bool = i < drawn
		_set_shown(piece, show)
		if not show:
			continue
		piece.global_position = _slot(i)
		piece.scale = Vector3(width, base_scale * _gap(i) / float(Config.CARRY["stack_piece_h"]), width)
		piece.rotation.x = float(Config.CARRY["stack_tilt"])
		piece.rotation.y = facing + _yaw[i]


func _set_shown(piece: Node3D, shown: bool) -> void:
	piece.visible = shown
	var drawn: MeshInstance3D = piece as MeshInstance3D
	if drawn != null:
		drawn.mesh = Steak.mesh() if shown else null
	if not shown:
		piece.position = Vector3(0.0, float(Config.CARRY["hide_y"]), 0.0)


func _on_capacity_changed(_cur: int, _max_value: int) -> void:
	Events.stack_changed.emit(carried, GameState.capacity)
