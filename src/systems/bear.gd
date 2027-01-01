extends Node3D
## One pooled polar bear. Moved by code, not by physics. SPEC 6.4 and 9.2.

enum State { WANDER, LOOK, DEAD, CLIMB, DYING }

var hp: int = 3
var alive: bool = true
var state: int = State.WANDER
var field_min: Vector3 = Vector3(-8, 0, -24)
var field_max: Vector3 = Vector3(8, 0, -15)
var player: Node3D = null
var group: Array[Node3D] = []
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
var _flash_mat: StandardMaterial3D = null
var _flash_paint: StandardMaterial3D = null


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
		_keep_off_player(delta)
		return
	if player != null and _notices_player():
		state = State.LOOK
		_step_look(delta)
	else:
		state = State.WANDER
		_step_wander(delta)
		_clamp_to_field(delta)
	_separate(neighbours)
	_keep_off_player(delta)


## A whole group notices the hunter together, so fights are against a pack.
func _notices_player() -> bool:
	var look: float = float(Config.MAP["bear_look_range"])
	var dist: float = global_position.distance_to(player.global_position)
	if dist <= look:
		return true
	if not curious or dist > look * 1.6:
		return false
	for mate: Node3D in group:
		if mate != self and mate.alive and mate.global_position.distance_to(player.global_position) <= look:
			return true
	return false


func _step_look(delta: float) -> void:
	var to_player: Vector3 = _flat(player.global_position - global_position)
	var dist: float = to_player.length()
	var stop: float = float(Config.BEARS["approach_stop"])
	var yaw: float = atan2(to_player.x, to_player.z)
	var goal: Vector3 = _fight_goal(stop)
	var to_goal: float = _flat(goal - global_position).length()
	if curious and to_goal > 0.40 and dist > float(Config.BEARS["player_gap"]) - 0.05:
		# Stay in the field. The hunter walks in; the pack does not meet them on the path.
		var inside: bool = player.global_position.z <= field_max.z + 0.4 and player.global_position.z >= field_min.z - 0.4 \
			and absf(player.global_position.x) <= field_max.x + 0.4
		if not inside:
			rotation.y = rotate_toward(rotation.y, yaw, float(Config.BEARS["turn_speed"]) * delta)
			_play("idle")
			return
		_walk_toward(goal, float(Config.BEARS["approach_speed"]), float(Config.BEARS["fight_turn"]), delta)
		return
	var turn: float = float(Config.BEARS["turn_speed"])
	if dist <= float(Config.BEARS["fight_range"]):
		turn = float(Config.BEARS["fight_turn"])
		# Show the flank to the hunter, with the head toward the camera where possible.
		var flank: float = deg_to_rad(float(Config.BEARS["flank_deg"]))
		yaw += flank if cos(yaw + flank) >= cos(yaw - flank) else -flank
	rotation.y = rotate_toward(rotation.y, yaw, turn * delta)
	_play("idle")


## Turn first and walk along the facing, so bears do not skate sideways.
func _walk_toward(goal: Vector3, speed: float, turn: float, delta: float) -> void:
	var to_goal: Vector3 = _flat(goal - global_position)
	var dist: float = to_goal.length()
	if dist < 0.01:
		return
	var yaw: float = atan2(to_goal.x, to_goal.z)
	rotation.y = rotate_toward(rotation.y, yaw, turn * delta)
	var off: float = absf(wrapf(yaw - rotation.y, -PI, PI))
	var pace: float = speed * clampf(1.0 - off / 1.6, 0.15, 1.0)
	var heading := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	global_position += heading * minf(pace * delta, dist)
	_clamp_hard()
	_play("walk")
	if _anim != null:
		_anim.speed_scale = clampf(pace / float(Config.BEARS["walk_clip_speed"]), 0.6, 2.4)


## Stand beside the hunter, left and right of the camera, so the strike stays in view.
func _fight_goal(stop: float) -> Vector3:
	var living: Array[Node3D] = []
	for mate: Node3D in group:
		if mate.alive and mate.state != State.CLIMB and mate.state != State.DEAD and mate.state != State.DYING:
			living.append(mate)
	var index: int = living.find(self)
	if index < 0:
		index = 0
	# Stay on the side the bear already occupies, so the walk does not cross the hunter.
	var side: float = 1.0 if global_position.x >= player.global_position.x else -1.0
	var row: int = 0
	for mate: Node3D in living:
		if mate == self:
			continue
		var mate_side: float = 1.0 if mate.global_position.x >= player.global_position.x else -1.0
		if mate_side == side and living.find(mate) < index:
			row += 1
	var gap: float = float(Config.BEARS["separation"])
	var goal: Vector3 = player.global_position + Vector3(side * stop, 0.0, -0.35 - float(row) * gap)
	goal.x = clampf(goal.x, field_min.x + 0.4, field_max.x - 0.4)
	goal.z = clampf(goal.z, field_min.z + 0.4, field_max.z - 0.4)
	return goal


func _step_wander(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		_play("idle")
		return
	_wait -= delta
	if _flat(_target - global_position).length() < 0.35 or _wait <= 0.0:
		_pick_target()
		_rest = rng.randf_range(float(Config.BEARS["rest_min"]), float(Config.BEARS["rest_max"]))
		_play("idle")
		return
	_walk_toward(_target, float(Config.BEARS["wander_speed"]), float(Config.BEARS["turn_speed"]), delta)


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
		_clamp_hard()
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
	_flash = 0.0
	_clear_flash()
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
	position.y = -float(Config.BEARS["sink_depth"]) * down
	var thrown: float = 1.0 - (1.0 - minf(t * 3.0, 1.0)) * (1.0 - minf(t * 3.0, 1.0))
	# Slide toward the camera and to the side the bear already occupies, so the sink stays in view.
	var side_x: float = 1.0
	if player != null and global_position.x < player.global_position.x:
		side_x = -1.0
	var knock := Vector3(side_x, 0.0, 0.45).normalized()
	_set_body_offset(knock * float(Config.BEARS["death_knock"]) * thrown)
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
	_flash_paint = StandardMaterial3D.new()
	_flash_paint.albedo_color = Color(1, 1, 1)
	_flash_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_paint.emission_enabled = true
	_flash_paint.emission = Color(1, 1, 1)
	_flash_paint.emission_energy_multiplier = float(Config.BEARS["flash_emit"])


func _show_flash() -> void:
	_flash_mat.albedo_color.a = float(Config.BEARS["flash_alpha"])
	# Overlay only. Painting the mesh white erased the face, legs and fur.
	_set_overlay(_flash_mat)


func _clear_flash() -> void:
	_set_overlay(null)
	_set_paint(null)


func _set_paint(mat: Material) -> void:
	_apply_paint(self, mat)


func _apply_paint(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for child: Node in node.get_children():
		_apply_paint(child, mat)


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
	_clamp_hard()


func _keep_off_player(delta: float) -> void:
	if player == null:
		return
	var gap: float = float(Config.BEARS["player_gap"])
	var away: Vector3 = _flat(global_position - player.global_position)
	var dist: float = away.length()
	if dist < 0.001 or dist >= gap:
		return
	var give: float = minf(gap - dist, maxf(float(Config.BEARS["shove_speed"]) * delta, gap * 0.6 - dist))
	global_position += away / dist * give
	_clamp_hard()


func _clamp_to_field(delta: float) -> void:
	var inside := Vector3(clampf(global_position.x, field_min.x, field_max.x), 0.0, clampf(global_position.z, field_min.z, field_max.z))
	global_position = global_position.move_toward(inside, float(Config.BEARS["wander_speed"]) * delta)


func _clamp_hard() -> void:
	var give: float = float(Config.BEARS["edge_give"])
	global_position.x = clampf(global_position.x, field_min.x - give, field_max.x + give)
	global_position.z = clampf(global_position.z, field_min.z - give, field_max.z + give)
	if state != State.CLIMB and state != State.DYING:
		global_position.y = 0.0


func _pick_target() -> void:
	var slot: int = group.find(self)
	var leader: Node3D = null
	for mate: Node3D in group:
		if mate == self:
			break
		if mate.alive:
			leader = mate
			break
	if leader != null:
		var angle: float = float(slot) * TAU / float(group.size())
		var lead: Vector3 = leader.get("_target")
		_target = lead + Vector3(cos(angle), 0.0, sin(angle)) * float(Config.BEARS["pair_spread"])
	else:
		var reach: float = float(Config.BEARS["wander_reach"])
		_target = global_position + Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
		_target = _target.lerp(home, float(Config.BEARS["home_bias"]))
	_target.x = clampf(_target.x, field_min.x + 0.6, field_max.x - 0.6)
	_target.z = clampf(_target.z, field_min.z + 0.6, field_max.z - 0.6)
	_wait = rng.randf_range(float(Config.BEARS["wander_min"]), float(Config.BEARS["wander_max"]))


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _restart(clip_name: String) -> void:
	if _anim == null or not _anim.has_animation(clip_name):
		return
	_anim.speed_scale = 1.0
	_anim.stop()
	_anim.play(clip_name, 0.0)
	_playing = clip_name


func _play(clip_name: String) -> void:
	if _anim == null or _playing == clip_name:
		return
	if _anim.has_animation(clip_name):
		_anim.speed_scale = 1.0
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
