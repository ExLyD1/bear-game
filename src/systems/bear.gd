extends Node3D
## One pooled polar bear. Moved by code, not by physics. SPEC 6.4 and 9.2.

enum State { WANDER, LOOK, DEAD, CLIMB, DYING }

var hp: int = 3
var alive: bool = true
var state: int = State.WANDER
var field_min: Vector3 = Vector3(-8, 0, -22)
var field_max: Vector3 = Vector3(8, 0, -13)
var player: Node3D = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var respawn_left: float = 0.0

var _target: Vector3 = Vector3.ZERO
var _anim: AnimationPlayer = null
var _playing: String = ""
var _wait: float = 0.0
var _climb: float = 0.0
var _freeze: float = 0.0
var _squash: float = 0.0
var _flash: float = 0.0
var _sink: float = 0.0
var _flash_mat: StandardMaterial3D = null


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
	_ensure_flash()
	_clear_flash()
	rotation.y = 0.0
	_pick_target()
	_play("idle")


func step(delta: float, neighbours: Array[Node3D]) -> void:
	_step_feedback(delta)
	if state == State.DEAD:
		return
	if state == State.DYING:
		_step_death(delta)
		return
	if state == State.CLIMB:
		_step_climb(delta)
		return
	if _freeze > 0.0:
		_freeze -= delta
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


func take_hit(damage: int, from: Vector3) -> void:
	if not alive or state == State.CLIMB or state == State.DYING:
		return
	hp = maxi(hp - damage, 0)
	_freeze = float(Config.BEARS["hit_freeze"])
	_squash = float(Config.BEARS["hit_squash_time"])
	_flash = float(Config.BEARS["flash_time"])
	_show_flash()
	var away := Vector3(global_position.x - from.x, 0.0, global_position.z - from.z)
	if away.length_squared() > 0.0001:
		global_position += away.normalized() * float(Config.BEARS["hit_push"])
		_clamp_to_field()
	_play("flinch")
	_playing = "flinch"


func kill() -> void:
	if not alive:
		return
	alive = false
	state = State.DYING
	_sink = 0.0
	_freeze = float(Config.BEARS["death_freeze"])
	_flash = 0.0
	_clear_flash()
	_play("death")
	_playing = "death"


func begin_climb(at: Vector3) -> void:
	global_position = Vector3(at.x, -float(Config.BEARS["sink_depth"]), at.z)
	visible = true
	alive = true
	state = State.CLIMB
	_climb = 0.0
	scale = Vector3(0.35, 0.2, 0.35)
	hp = int(Config.BEARS["polar_hp"])
	_play("idle")


func _step_feedback(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			_clear_flash()
	if _squash > 0.0 and state != State.DYING and state != State.CLIMB:
		_squash -= delta
		var span: float = float(Config.BEARS["hit_squash_time"])
		var t: float = 1.0 - clampf(_squash / span, 0.0, 1.0)
		var squash: float = float(Config.BEARS["hit_squash"])
		var amount: float = squash if t < 0.5 else lerpf(squash, 1.0, (t - 0.5) * 2.0)
		scale = Vector3(1.0 / amount, amount, 1.0 / amount)
		if _squash <= 0.0:
			scale = Vector3.ONE


func _step_death(delta: float) -> void:
	if _freeze > 0.0:
		_freeze -= delta
		return
	_sink += delta
	var duration: float = float(Config.BEARS["death_sink"])
	var t: float = clampf(_sink / duration, 0.0, 1.0)
	position.y = lerpf(0.0, -float(Config.BEARS["sink_depth"]), t)
	var pop: float = 1.0 + 0.25 * sin(t * PI)
	scale = Vector3(pop, lerpf(1.0, 0.2, t), pop)
	if t >= 1.0:
		visible = false
		state = State.DEAD
		position.y = 0.0
		scale = Vector3.ONE
		_clear_flash()


func _ensure_flash() -> void:
	if _flash_mat != null:
		return
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_color = Color(1, 1, 1, float(Config.BEARS["flash_alpha"]))
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1, 1, 1)
	_flash_mat.emission_energy_multiplier = float(Config.BEARS["flash_emit"])


func _show_flash() -> void:
	_set_overlay(_flash_mat)


func _clear_flash() -> void:
	_set_overlay(null)


func _set_overlay(mat: Material) -> void:
	_apply_overlay(self, mat)


func _apply_overlay(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_overlay = mat
	for child: Node in node.get_children():
		_apply_overlay(child, mat)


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
