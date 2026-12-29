extends Node3D
## One pooled polar bear. Moved by code, not by physics. SPEC 6.4 and 9.2.

enum State { WANDER, LOOK, DEAD, CLIMB, DYING }

var hp: int = 3
var alive: bool = true
var state: int = State.WANDER
var field_min: Vector3 = Vector3(-8, 0, -24)
var field_max: Vector3 = Vector3(8, 0, -15)
var player: Node3D = null
var partner: Node3D = null
var curious: bool = true
var home: Vector3 = Vector3.ZERO
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var respawn_left: float = 0.0

var _target: Vector3 = Vector3.ZERO
var _anim: AnimationPlayer = null
var _body: Node3D = null
var _playing: String = ""
var _wait: float = 0.0
var _rest: float = 0.0
var _climb: float = 0.0
var _freeze: float = 0.0
var _squash: float = 0.0
var _flash: float = 0.0
var _flinch: float = 0.0
var _recoil: float = 0.0
var _recoil_dir: Vector3 = Vector3.ZERO
var _sink: float = 0.0
var _side: float = 1.0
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
	home = global_position
	_side = 1.0 if seed_value % 2 == 0 else -1.0
	_anim = _find_player(self)
	if _anim != null:
		for clip_name: String in ["idle", "walk"]:
			if _anim.has_animation(clip_name):
				_anim.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
	for child: Node in get_children():
		if child is Node3D:
			_body = child as Node3D
			_body.scale = Vector3.ONE * float(Config.BEARS["body_scale"])
			break
	_ensure_flash()
	_clear_flash()
	rotation.y = rng.randf_range(-1.2, 1.2)
	_pick_target()
	_play("idle")
	if _anim != null:
		_anim.seek(rng.randf_range(0.0, 1.5), true)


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
	if _flinch > 0.0:
		_flinch -= delta
		state = State.LOOK
		_keep_off_player()
		return
	var look: float = float(Config.MAP["bear_look_range"])
	if player != null and global_position.distance_to(player.global_position) <= look:
		state = State.LOOK
		_step_look(delta)
	else:
		state = State.WANDER
		_step_wander(delta)
	_separate(neighbours)
	_keep_off_player()


func _step_look(delta: float) -> void:
	var to_player: Vector3 = _flat(player.global_position - global_position)
	var dist: float = to_player.length()
	var moved: bool = false
	var stop: float = float(Config.BEARS["approach_stop"])
	if curious and dist > stop:
		global_position += to_player / dist * minf(float(Config.BEARS["approach_speed"]) * delta, dist - stop)
		moved = true
	var turn: float = float(Config.BEARS["turn_speed"])
	var yaw: float = atan2(to_player.x, to_player.z)
	if dist <= float(Config.BEARS["fight_range"]):
		turn = float(Config.BEARS["fight_turn"])
		if absf(to_player.x) > 0.2:
			_side = -signf(to_player.x)
		# Show the flank to the hunter, with the head toward the camera where possible.
		var flank: float = deg_to_rad(float(Config.BEARS["flank_deg"]))
		yaw += flank if cos(yaw + flank) >= cos(yaw - flank) else -flank
		var wanted: float = float(Config.BEARS["sidestep_x"])
		if curious and absf(to_player.x) < wanted:
			var slide: float = minf(float(Config.BEARS["sidestep_speed"]) * delta, wanted - absf(to_player.x))
			global_position.x += _side * slide
			moved = true
	_clamp_to_field()
	rotation.y = rotate_toward(rotation.y, yaw, turn * delta)
	_play("walk" if moved else "idle")


func _step_wander(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		_play("idle")
		return
	_wait -= delta
	var to_target: Vector3 = _flat(_target - global_position)
	if to_target.length() < 0.35 or _wait <= 0.0:
		_pick_target()
		_rest = rng.randf_range(float(Config.BEARS["rest_min"]), float(Config.BEARS["rest_max"]))
		_play("idle")
		return
	var step_vec: Vector3 = to_target.normalized() * float(Config.BEARS["wander_speed"]) * delta
	global_position += step_vec
	_clamp_to_field()
	_face(global_position + step_vec, delta)
	_play("walk")


func take_hit(damage: int, from: Vector3) -> void:
	if not alive or state == State.CLIMB or state == State.DYING:
		return
	hp = maxi(hp - damage, 0)
	_freeze = float(Config.BEARS["hit_freeze"])
	_squash = float(Config.BEARS["hit_squash_time"])
	_flinch = float(Config.BEARS["flinch_time"])
	_flash = float(Config.BEARS["flash_time"])
	_show_flash()
	var away: Vector3 = _flat(global_position - from)
	if away.length_squared() > 0.0001:
		_recoil_dir = away.normalized()
		_recoil = float(Config.BEARS["recoil_time"])
		global_position += _recoil_dir * float(Config.BEARS["hit_push"])
		_clamp_to_field()
	_restart("flinch")


func kill() -> void:
	if not alive:
		return
	alive = false
	state = State.DYING
	_sink = 0.0
	_flinch = 0.0
	_squash = 0.0
	_recoil = 0.0
	scale = Vector3.ONE
	_set_body_offset(Vector3.ZERO)
	_freeze = float(Config.BEARS["death_freeze"])
	_restart("death")


func begin_climb(at: Vector3) -> void:
	global_position = Vector3(at.x, -float(Config.BEARS["sink_depth"]), at.z)
	visible = true
	alive = true
	state = State.CLIMB
	_climb = 0.0
	_flash = 0.0
	_clear_flash()
	_recoil_dir = Vector3.ZERO
	_set_body_offset(Vector3.ZERO)
	scale = Vector3(0.35, 0.2, 0.35)
	hp = int(Config.BEARS["polar_hp"])
	_play("idle")


func _step_feedback(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			_clear_flash()
		else:
			_flash_mat.albedo_color.a = float(Config.BEARS["flash_alpha"]) * clampf(_flash / float(Config.BEARS["flash_time"]) * 1.5, 0.0, 1.0)
	if state == State.DYING or state == State.CLIMB:
		return
	if _squash > 0.0:
		_squash -= delta
		var t: float = 1.0 - clampf(_squash / float(Config.BEARS["hit_squash_time"]), 0.0, 1.0)
		var amount: float = lerpf(float(Config.BEARS["hit_squash"]), 1.0, t * t)
		scale = Vector3(1.0 / amount, amount, 1.0 / amount)
		if _squash <= 0.0:
			scale = Vector3.ONE
	if _recoil > 0.0:
		_recoil = maxf(_recoil - delta, 0.0)
		var left: float = _recoil / float(Config.BEARS["recoil_time"])
		_set_body_offset(_recoil_dir * float(Config.BEARS["recoil"]) * left * left)


func _set_body_offset(world: Vector3) -> void:
	if _body != null:
		_body.position = world.rotated(Vector3.UP, -rotation.y)


func _step_death(delta: float) -> void:
	if _freeze > 0.0:
		_freeze -= delta
		return
	_sink += delta
	var t: float = clampf(_sink / float(Config.BEARS["death_sink"]), 0.0, 1.0)
	var pop_t: float = clampf(_sink / float(Config.BEARS["death_pop_time"]), 0.0, 1.0)
	var size: float = 1.0 + float(Config.BEARS["death_pop"]) * sin(pop_t * PI)
	var from: float = float(Config.BEARS["death_sink_from"])
	var down: float = clampf((t - from) / (1.0 - from), 0.0, 1.0)
	position.y = -float(Config.BEARS["sink_depth"]) * down * down
	var thrown: float = 1.0 - (1.0 - minf(t * 3.0, 1.0)) * (1.0 - minf(t * 3.0, 1.0))
	_set_body_offset(_recoil_dir * float(Config.BEARS["death_knock"]) * thrown)
	size *= lerpf(1.0, 0.3, down)
	scale = Vector3(size, size, size)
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
	_flash_mat.albedo_color.a = float(Config.BEARS["flash_alpha"])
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
	_climb += delta
	var t: float = clampf(_climb / float(Config.BEARS["climb_seconds"]), 0.0, 1.0)
	position.y = lerpf(-float(Config.BEARS["sink_depth"]), 0.0, t)
	var fat: float = lerpf(0.35, 1.0, t)
	scale = Vector3(fat, lerpf(0.2, 1.0, t), fat)
	if t >= 1.0:
		position.y = 0.0
		scale = Vector3.ONE
		state = State.WANDER
		_pick_target()


func _separate(neighbours: Array[Node3D]) -> void:
	var gap: float = float(Config.BEARS["separation"])
	var weight: float = float(Config.BEARS["depth_weight"])
	for other: Node3D in neighbours:
		if other == self or not other.alive:
			continue
		var push: Vector3 = _flat(global_position - other.global_position)
		push.z *= weight
		var dist: float = push.length()
		if dist < 0.001 or dist >= gap:
			continue
		push = push / dist * (gap - dist) * 0.5
		push.z /= weight
		global_position += push
	_clamp_to_field()


func _keep_off_player() -> void:
	if player == null:
		return
	var gap: float = float(Config.BEARS["player_gap"])
	var away: Vector3 = _flat(global_position - player.global_position)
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
	if partner != null and partner.alive:
		# Walk abreast of the partner so both fit in one swing.
		var lead: Vector3 = partner.get("_target")
		var side: float = 1.0 if lead.x < (field_min.x + field_max.x) * 0.5 else -1.0
		_target = lead + Vector3(side * float(Config.BEARS["pair_spread"]), 0.0, rng.randf_range(-0.8, 0.8))
	else:
		var reach: float = float(Config.BEARS["wander_reach"])
		_target = global_position + Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
		_target = _target.lerp(home, float(Config.BEARS["home_bias"]))
	_target.x = clampf(_target.x, field_min.x + 0.6, field_max.x - 0.6)
	_target.z = clampf(_target.z, field_min.z + 0.6, field_max.z - 0.6)
	_wait = rng.randf_range(float(Config.BEARS["wander_min"]), float(Config.BEARS["wander_max"]))


func _face(point: Vector3, delta: float) -> void:
	var flat: Vector3 = _flat(point - global_position)
	if flat.length_squared() < 0.0001:
		return
	rotation.y = rotate_toward(rotation.y, atan2(flat.x, flat.z), float(Config.BEARS["turn_speed"]) * delta)


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _restart(clip_name: String) -> void:
	if _anim == null or not _anim.has_animation(clip_name):
		return
	_anim.stop()
	_anim.play(clip_name, 0.0)
	_playing = clip_name


func _play(clip_name: String) -> void:
	if _anim == null or _playing == clip_name:
		return
	if _anim.has_animation(clip_name):
		_anim.play(clip_name, float(Config.BEARS["clip_blend"]))
		_playing = clip_name


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_player(child)
		if found != null:
			return found
	return null
