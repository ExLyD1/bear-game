extends Node3D
## Loose meat. Pieces are created once and reused. SPEC 6.5 and 9.2.

var pieces: Array[Node3D] = []
var flight_target: Vector3 = Vector3.ZERO

var _vel: PackedVector3Array = PackedVector3Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _bounces: PackedInt32Array = PackedInt32Array()
var _live: PackedByteArray = PackedByteArray()
var _flying: PackedByteArray = PackedByteArray()
var _fly_t: PackedFloat32Array = PackedFloat32Array()
var _fly_from: PackedVector3Array = PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var _cursor: int = 0
var _arrivals: int = 0
var _hunter_at: Vector3 = Vector3.ZERO
var _has_hunter: bool = false
var _stagger: float = 0.0


func _ready() -> void:
	_rng.seed = 3101
	_build_pool()
	Events.bear_died.connect(_on_bear_died)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	var gravity: float = float(Config.CARRY["gravity"])
	var lifetime: float = float(Config.CARRY["lifetime"])
	var fade_time: float = float(Config.CARRY["fade_time"])
	var rest_y: float = float(Config.CARRY["rest_y"])
	var bounce: float = float(Config.CARRY["bounce"])
	var slide: float = float(Config.CARRY["slide"])
	var spin: float = float(Config.CARRY["spin"])
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	var flight: float = float(Config.CARRY["flight"])
	var arc: float = float(Config.CARRY["flight_arc"])
	var tumble: float = float(Config.CARRY["tumble"])
	var pop_time: float = float(Config.CARRY["burst_pop_time"])
	_stagger = maxf(_stagger - delta, 0.0)
	for i: int in pieces.size():
		if _live[i] == 0:
			continue
		_age[i] += delta
		if _age[i] >= lifetime and _flying[i] == 0:
			_hide(i)
			continue
		var piece: Node3D = pieces[i]
		if _flying[i] == 1:
			_fly_t[i] += delta
			if _fly_t[i] < 0.0:
				continue
			var u: float = clampf(_fly_t[i] / flight, 0.0, 1.0)
			var pos: Vector3 = _fly_from[i].lerp(flight_target, u)
			pos.y += sin(u * PI) * arc
			piece.global_position = pos
			piece.rotation.x = 0.0
			piece.rotation.y += delta * spin
			if u >= 1.0:
				_arrivals += 1
				_hide(i)
			continue
		var vel: Vector3 = _vel[i]
		if _bounces[i] < 2:
			vel.y -= gravity * delta
			piece.global_position += vel * delta
			piece.rotation.y += delta * spin
			piece.rotation.x = sin(_age[i] * 14.0) * tumble * (1.0 - float(_bounces[i]) * 0.6)
			if piece.global_position.y <= rest_y and vel.y < 0.0:
				piece.global_position.y = rest_y
				if _bounces[i] == 0:
					vel = Vector3(vel.x * slide, -vel.y * bounce, vel.z * slide)
					_bounces[i] = 1
				else:
					vel = Vector3.ZERO
					_bounces[i] = 2
					piece.rotation.x = 0.0
			_vel[i] = vel
		var shown: float = meat_scale
		if _age[i] < pop_time:
			shown *= lerpf(0.4, 1.0, _age[i] / pop_time)
		var fade_left: float = lifetime - _age[i]
		if fade_left < fade_time:
			shown = meat_scale * maxf(fade_left / fade_time, 0.0)
		piece.scale = Vector3(shown, shown, shown)


func clear_loose() -> void:
	for i: int in pieces.size():
		if _live[i] == 1:
			_hide(i)


func living_count() -> int:
	var n: int = 0
	for i: int in _live.size():
		if _live[i] == 1:
			n += 1
	return n


func _on_bear_died(pos: Vector3) -> void:
	var count: int = int(Config.BEARS["polar_meat"])
	var centre: float = _rng.randf_range(0.0, TAU)
	var fan: float = PI
	var toward := Vector3(_hunter_at.x - pos.x, 0.0, _hunter_at.z - pos.z)
	# Throw the fountain toward whoever made the kill, so the reward is in reach.
	if _has_hunter and toward.length() > 0.5 and toward.length() < float(Config.COMBAT["hit_radius"]) * 1.5:
		centre = atan2(toward.z, toward.x)
		fan = deg_to_rad(float(Config.CARRY["fan_deg"]))
	for n: int in count:
		var share: float = (float(n) + 0.5) / float(count) * 2.0 - 1.0
		var angle: float = centre + share * fan * 1.4 + _rng.randf_range(-0.2, 0.2)
		_burst(pos, _keep_inside(pos, angle), float(n) / float(maxi(count - 1, 1)))


func _keep_inside(pos: Vector3, angle: float) -> float:
	var margin: float = float(Config.CARRY["loose_margin"])
	var lo := Vector2(float(Config.MAP["field_a_min_x"]) - margin, float(Config.MAP["field_a_min_z"]) - margin)
	var hi := Vector2(float(Config.MAP["field_a_max_x"]) + margin, float(Config.MAP["field_a_max_z"]) + margin)
	var here := Vector2(pos.x, pos.z)
	var area := Rect2(lo, hi - lo)
	if not area.has_point(here) or area.has_point(here + Vector2.from_angle(angle) * margin):
		return angle
	return (area.get_center() - here).angle() + _rng.randf_range(-0.6, 0.6)


func _build_pool() -> void:
	var packed: PackedScene = load("res://assets/models/meat.glb") as PackedScene
	if packed == null:
		push_error("meat_pool.gd: meat.glb is missing")
		return
	var count: int = int(Config.CARRY["loose_limit"])
	_vel.resize(count)
	_age.resize(count)
	_bounces.resize(count)
	_live.resize(count)
	_flying.resize(count)
	_fly_t.resize(count)
	_fly_from.resize(count)
	for i: int in count:
		var piece: Node3D = packed.instantiate() as Node3D
		piece.name = "Meat_%d" % i
		piece.visible = false
		var meat_scale: float = float(Config.CARRY["piece_scale"])
		piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
		add_child(piece)
		pieces.append(piece)
		_live[i] = 0
		_flying[i] = 0


func flying_count() -> int:
	var n: int = 0
	for i: int in _flying.size():
		if _flying[i] == 1:
			n += 1
	return n


func take_arrivals() -> int:
	var n: int = _arrivals
	_arrivals = 0
	return n


func begin_pickups(from: Vector3, room: int) -> int:
	var started: int = 0
	_hunter_at = from
	_has_hunter = true
	var magnet: float = float(Config.CARRY["magnet"])
	var magnet_sq: float = magnet * magnet
	var ready_after: float = float(Config.CARRY["collect_after"])
	for i: int in pieces.size():
		if started >= room:
			break
		if _live[i] == 0 or _flying[i] == 1:
			continue
		if _age[i] < ready_after or _bounces[i] == 0:
			continue
		var piece: Node3D = pieces[i]
		var dx: float = piece.global_position.x - from.x
		var dz: float = piece.global_position.z - from.z
		if dx * dx + dz * dz > magnet_sq:
			continue
		_flying[i] = 1
		_fly_t[i] = -_stagger
		_stagger = minf(_stagger + float(Config.CARRY["pickup_stagger"]), float(Config.CARRY["flight"]))
		_vel[i] = Vector3.ZERO
		_fly_from[i] = piece.global_position
		started += 1
	return started


func _burst(pos: Vector3, angle: float, share: float) -> void:
	var i: int = _cursor
	_cursor = (_cursor + 1) % pieces.size()
	if _live[i] == 1:
		_hide(i)
	var piece: Node3D = pieces[i]
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
	piece.visible = true
	piece.global_position = Vector3(pos.x, float(Config.CARRY["spawn_y"]), pos.z)
	var side: float = _rng.randf_range(float(Config.CARRY["pop_side_min"]), float(Config.CARRY["pop_side_max"]))
	var up: float = lerpf(float(Config.CARRY["pop_up_min"]), float(Config.CARRY["pop_up_max"]), share)
	piece.rotation = Vector3(0.0, _rng.randf() * TAU, 0.0)
	_vel[i] = Vector3(cos(angle) * side, up, sin(angle) * side)
	_age[i] = 0.0
	_bounces[i] = 0
	_live[i] = 1
	_flying[i] = 0
	Events.meat_spawned.emit(piece)


func _hide(i: int) -> void:
	_live[i] = 0
	_flying[i] = 0
	pieces[i].visible = false
	_vel[i] = Vector3.ZERO
	pieces[i].rotation.x = 0.0
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	pieces[i].scale = Vector3(meat_scale, meat_scale, meat_scale)
