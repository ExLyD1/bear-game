extends Node3D
## One pooled polar bear. Moved by code, not by physics. SPEC 6.4 and 9.2.

var hp: int = 3
var alive: bool = true
var field_min: Vector3 = Vector3(-8, 0, -17)
var field_max: Vector3 = Vector3(8, 0, -8)
var player: Node3D = null
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _target: Vector3 = Vector3.ZERO
var _anim: AnimationPlayer = null
var _playing: String = ""
var _wait: float = 0.0


func setup(seed_value: int, min_corner: Vector3, max_corner: Vector3, who: Node3D) -> void:
	rng.seed = seed_value
	field_min = min_corner
	field_max = max_corner
	player = who
	hp = int(Config.BEARS["polar_hp"])
	alive = true
	_anim = _find_player(self)
	_pick_target()
	_play("idle")


func _process(delta: float) -> void:
	if not alive:
		return
	var speed: float = float(Config.BEARS["wander_speed"])
	var look: float = float(Config.MAP["bear_look_range"])
	if player != null and global_position.distance_to(player.global_position) < look:
		_face(player.global_position, delta)
		_play("idle")
		return
	_wait -= delta
	var to_target: Vector3 = _target - global_position
	to_target.y = 0.0
	if to_target.length() < 0.25 or _wait <= 0.0:
		_pick_target()
		_play("idle")
		return
	var step: Vector3 = to_target.normalized() * speed * delta
	global_position += step
	global_position.x = clampf(global_position.x, field_min.x, field_max.x)
	global_position.z = clampf(global_position.z, field_min.z, field_max.z)
	_face(global_position + step, delta)
	_play("walk")


func _pick_target() -> void:
	_target = Vector3(
		rng.randf_range(field_min.x, field_max.x),
		0.0,
		rng.randf_range(field_min.z, field_max.z)
	)
	_wait = rng.randf_range(1.5, 3.5)


func _face(point: Vector3, delta: float) -> void:
	var flat := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length_squared() < 0.0001:
		return
	var yaw: float = atan2(flat.x, flat.z)
	rotation.y = rotate_toward(rotation.y, yaw, 4.0 * delta)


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
