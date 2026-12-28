extends Node3D
## One pooled polar bear. Moved by code, not by physics. SPEC 6.4 and 9.2.

enum State { WANDER, LOOK, DEAD, CLIMB }

var hp: int = 3
var alive: bool = true
var state: int = State.WANDER
var field_min: Vector3 = Vector3(-8, 0, -17)
var field_max: Vector3 = Vector3(8, 0, -8)
var player: Node3D = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var respawn_left: float = 0.0

var _target: Vector3 = Vector3.ZERO
var _anim: AnimationPlayer = null
var _playing: String = ""
var _wait: float = 0.0
var _climb: float = 0.0


func setup(seed_value: int, min_corner: Vector3, max_corner: Vector3, who: Node3D) -> void:
	rng.seed = seed_value
	field_min = min_corner
	field_max = max_corner
	player = who
	hp = int(Config.BEARS["polar_hp"])
	alive = true
	state = State.WANDER
	visible = true
	scale = Vector3.ONE
	position.y = 0.0
	_anim = _find_player(self)
	rotation.y = 0.0
	_pick_target()
	_play("idle")


func step(delta: float, neighbours: Array[Node3D]) -> void:
	if state == State.DEAD:
		return
	if state == State.CLIMB:
		_step_climb(delta)
		return
	var look: float = float(Config.MAP["bear_look_range"])
	if player != null and global_position.distance_to(player.global_position) <= look:
		state = State.LOOK
		_face(player.global_position, delta)
		_play("idle")
		_separate(neighbours)
		_keep_off_player()
		return
	state = State.WANDER
	_wait -= delta
	var to_target: Vector3 = _target - global_position
	to_target.y = 0.0
	if to_target.length() < 0.35 or _wait <= 0.0:
		_pick_target()
		_play("idle")
		_separate(neighbours)
		_keep_off_player()
		return
	var speed: float = float(Config.BEARS["wander_speed"])
	var step_vec: Vector3 = to_target.normalized() * speed * delta
	global_position += step_vec
	_clamp_to_field()
	_face(global_position + step_vec, delta)
	_play("walk")
	_separate(neighbours)
	_keep_off_player()


func take_hit(damage: int) -> void:
	if not alive or state == State.CLIMB:
		return
	hp = maxi(hp - damage, 0)
	_play("flinch")
	_playing = "flinch"


func kill() -> void:
	if not alive:
		return
	alive = false
	state = State.DEAD
	visible = false
	position.y = 0.0
	scale = Vector3.ONE
	_playing = ""


func begin_climb(at: Vector3) -> void:
	global_position = Vector3(at.x, -float(Config.BEARS["sink_depth"]), at.z)
	visible = true
	alive = true
	state = State.CLIMB
	_climb = 0.0
	scale = Vector3(0.35, 0.2, 0.35)
	hp = int(Config.BEARS["polar_hp"])
	_play("idle")


func _step_climb(delta: float) -> void:
	var duration: float = float(Config.BEARS["climb_seconds"])
	_climb += delta
	var t: float = clampf(_climb / duration, 0.0, 1.0)
	var depth: float = float(Config.BEARS["sink_depth"])
	position.y = lerpf(-depth, 0.0, t)
	var fat: float = lerpf(0.35, 1.0, t)
	scale = Vector3(fat, lerpf(0.2, 1.0, t), fat)
	if t >= 1.0:
		position.y = 0.0
		scale = Vector3.ONE
		state = State.WANDER
		_pick_target()


func _separate(neighbours: Array[Node3D]) -> void:
	var gap: float = float(Config.BEARS["separation"])
	for other: Node3D in neighbours:
		if other == self or not other.alive:
			continue
		var push := Vector3(global_position.x - other.global_position.x, 0.0, global_position.z - other.global_position.z)
		var dist: float = push.length()
		if dist < 0.001 or dist >= gap:
			continue
		global_position += push / dist * (gap - dist) * 0.5
	_clamp_to_field()


func _keep_off_player() -> void:
	if player == null:
		return
	var gap: float = float(Config.BEARS["player_gap"])
	var away := Vector3(global_position.x - player.global_position.x, 0.0, global_position.z - player.global_position.z)
	var dist: float = away.length()
	if dist < 0.001 or dist >= gap:
		return
	global_position += away / dist * (gap - dist)
	_clamp_to_field()


func _clamp_to_field() -> void:
	global_position.x = clampf(global_position.x, field_min.x, field_max.x)
	global_position.z = clampf(global_position.z, field_min.z, field_max.z)
	if state != State.CLIMB:
		global_position.y = 0.0


func _pick_target() -> void:
	_target = Vector3(
		rng.randf_range(field_min.x + 0.6, field_max.x - 0.6),
		0.0,
		rng.randf_range(field_min.z + 0.6, field_max.z - 0.6)
	)
	_wait = rng.randf_range(1.6, 3.4)


func _face(point: Vector3, delta: float) -> void:
	var flat := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length_squared() < 0.0001:
		return
	var yaw: float = atan2(flat.x, flat.z)
	rotation.y = rotate_toward(rotation.y, yaw, float(Config.BEARS["turn_speed"]) * delta)


func _play(clip_name: String) -> void:
	if _anim == null or _playing == clip_name:
		return
	if _anim.has_animation(clip_name):
		_anim.play(clip_name)
		_playing = clip_name


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_player(child)
		if found != null:
			return found
	return null
