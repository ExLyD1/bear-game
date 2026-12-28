extends Node3D
## Magnet pickup, the carry count and the swaying tower. SPEC 6.5 and 11.

const Words := preload("res://src/ui/strings.gd")

@export var player_path: NodePath = NodePath("../Player")
@export var pool_path: NodePath = NodePath("../MeatPool")

var carried: int = 0

var _player: Node3D = null
var _pool: Node = null
var _tag: Label3D = null
var _bob: float = 0.0
var _stack: Array[Node3D] = []
var _sway: PackedVector3Array = PackedVector3Array()
var _sway_vel: PackedVector3Array = PackedVector3Array()
var _prev_pos: Vector3 = Vector3.ZERO
var _stack_rng := RandomNumberGenerator.new()
var _squash: float = 0.0


func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_pool = get_node_or_null(pool_path)
	_tag = Label3D.new()
	_tag.name = "CarryTag"
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = int(Config.CARRY["tag_font"])
	_tag.outline_size = int(Config.CARRY["tag_outline"])
	_tag.pixel_size = float(Config.CARRY["tag_pixel"])
	_tag.modulate = Color("#fff6e8")
	_tag.outline_modulate = Color("#1b2430")
	_tag.no_depth_test = true
	_tag.visible = false
	add_child(_tag)
	_stack_rng.seed = 3303
	_build_stack()
	if _player != null:
		_prev_pos = _player.global_position
	Events.capacity_changed.connect(_on_capacity_changed)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if _player == null or _pool == null:
		return
	_bob += delta * float(Config.CARRY["tag_bob_speed"])
	var target: Vector3 = _player.global_position + Vector3(0.0, _stack_top(), 0.0)
	_pool.set("flight_target", target)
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
	if room > 0:
		_pool.call("begin_pickups", _player.global_position, room)
	_update_stack(delta)
	_update_tag()


func _update_tag() -> void:
	if _tag == null or _player == null:
		return
	var full: bool = carried >= GameState.capacity
	_tag.visible = carried > 0
	if full:
		_tag.text = Words.FULL
	else:
		_tag.text = "%d/%d" % [carried, GameState.capacity]
	var height: float = float(Config.CARRY["tag_height"]) + sin(_bob) * float(Config.CARRY["tag_bob"])
	height = maxf(height, _stack_top() + 0.55)
	_tag.global_position = _player.global_position + _stack_side() + Vector3(0.0, height, 0.0)


func take_one() -> bool:
	if carried <= 0:
		return false
	carried -= 1
	Events.stack_changed.emit(carried, GameState.capacity)
	return true


func settle_stack() -> void:
	for i: int in _sway.size():
		_sway[i] = Vector3.ZERO
		_sway_vel[i] = Vector3.ZERO
	if _player != null:
		_prev_pos = _player.global_position


func visible_stack_count() -> int:
	var n: int = 0
	for piece: Node3D in _stack:
		if piece.visible:
			n += 1
	return n


func _build_stack() -> void:
	var packed: PackedScene = load("res://assets/models/meat.glb") as PackedScene
	if packed == null:
		return
	var count: int = int(Config.CARRY["stack_drawn"])
	_sway.resize(count)
	_sway_vel.resize(count)
	var meat_scale: float = float(Config.CARRY["stack_scale"])
	for i: int in count:
		var piece: Node3D = packed.instantiate() as Node3D
		piece.name = "Stack_%d" % i
		piece.visible = false
		piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
		add_child(piece)
		_stack.append(piece)
		_sway[i] = Vector3.ZERO
		_sway_vel[i] = Vector3.ZERO


func _drawn_count() -> int:
	if carried <= 0:
		return 0
	return mini(carried, int(Config.CARRY["stack_drawn"]))


func _piece_gap() -> float:
	var drawn: int = _drawn_count()
	var gap: float = float(Config.CARRY["stack_piece_h"])
	if carried > drawn and drawn > 0:
		gap *= minf(float(carried) / float(drawn), float(Config.CARRY["stack_tall_max"]))
	return gap


func _stack_side() -> Vector3:
	return Vector3(0.85, 0.0, 0.0)


func _stack_top() -> float:
	var drawn: int = _drawn_count()
	if drawn <= 0:
		return float(Config.CARRY["tag_height"])
	return float(Config.CARRY["stack_base"]) + float(drawn) * _piece_gap()


func _update_stack(delta: float) -> void:
	if _player == null or delta <= 0.0:
		return
	var vel: Vector3 = (_player.global_position - _prev_pos) / delta
	_prev_pos = _player.global_position
	vel.y = 0.0
	var drawn: int = _drawn_count()
	var gap: float = _piece_gap()
	# Yaw 0 faces +Z, so the pack sits on local -Z.
	var back: Vector3 = -_player.global_transform.basis.z * float(Config.CARRY["stack_back"])
	var spring: float = float(Config.CARRY["stack_spring"])
	var damp: float = float(Config.CARRY["stack_damp"])
	var lean: float = float(Config.CARRY["stack_lean"])
	if _squash > 0.0:
		_squash = maxf(_squash - delta, 0.0)
	var squash: float = 1.0
	if _squash > 0.0:
		squash = float(Config.CARRY["stack_squash"])
	for i: int in _stack.size():
		var piece: Node3D = _stack[i]
		if i >= drawn:
			piece.visible = false
			continue
		piece.visible = true
		var meat_scale: float = float(Config.CARRY["stack_scale"])
		var tall: float = 1.0
		if carried > drawn and drawn > 0:
			tall = minf(float(carried) / float(drawn), float(Config.CARRY["stack_tall_max"]))
		piece.scale = Vector3(meat_scale, meat_scale * tall * squash, meat_scale)
		var lag: float = float(i + 1) / float(maxi(drawn, 1))
		var target: Vector3 = -vel * lean * lag
		var sway: Vector3 = _sway[i]
		var sway_vel: Vector3 = _sway_vel[i]
		sway_vel += (target - sway) * spring * delta
		sway_vel *= maxf(1.0 - damp * delta, 0.0)
		sway += sway_vel * delta
		_sway[i] = sway
		_sway_vel[i] = sway_vel
		var height: float = float(Config.CARRY["stack_base"]) + float(i) * gap
		piece.global_position = _player.global_position + back + Vector3(sway.x, height, sway.z)
		piece.rotation.y = _player.rotation.y + float(i) * float(Config.CARRY["stack_yaw"])


func _on_capacity_changed(_cur: int, _max_value: int) -> void:
	Events.stack_changed.emit(carried, GameState.capacity)
