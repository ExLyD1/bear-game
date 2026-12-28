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
			var flight: float = float(Config.CARRY["flight"])
			var u: float = clampf(_fly_t[i] / flight, 0.0, 1.0)
			var pos: Vector3 = _fly_from[i].lerp(flight_target, u)
			pos.y += sin(u * PI) * float(Config.CARRY["flight_arc"])
			piece.global_position = pos
			if u >= 1.0:
				_arrivals += 1
				_hide(i)
			continue
		var vel: Vector3 = _vel[i]
		vel.y -= gravity * delta
		piece.global_position += vel * delta
		if piece.global_position.y <= rest_y and vel.y < 0.0:
			piece.global_position.y = rest_y
			if _bounces[i] == 0:
				vel.y = -vel.y * bounce
				vel.x *= slide
				vel.z *= slide
				_bounces[i] = 1
			else:
				vel = Vector3.ZERO
		_vel[i] = vel
		piece.rotation.y += delta * spin
		var fade_left: float = lifetime - _age[i]
		if fade_left < fade_time:
			var shown: float = meat_scale * maxf(fade_left / fade_time, 0.0)
			piece.scale = Vector3(shown, shown, shown)


func clear_loose() -> void:
	for i: int in pieces.size():
		if _flying[i] == 0:
			_hide(i)


func living_count() -> int:
	var n: int = 0
	for i: int in _live.size():
		if _live[i] == 1:
			n += 1
	return n


func _on_bear_died(pos: Vector3) -> void:
	var count: int = int(Config.BEARS["polar_meat"])
	for _i: int in count:
		_burst(pos)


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
	var magnet: float = float(Config.CARRY["magnet"])
	var magnet_sq: float = magnet * magnet
	var ready_after: float = float(Config.CARRY["collect_after"])
	for i: int in pieces.size():
		if started >= room:
			break
		if _live[i] == 0 or _flying[i] == 1:
			continue
		if _age[i] < ready_after or _vel[i] != Vector3.ZERO:
			continue
		var piece: Node3D = pieces[i]
		var dx: float = piece.global_position.x - from.x
		var dz: float = piece.global_position.z - from.z
		if dx * dx + dz * dz > magnet_sq:
			continue
		_flying[i] = 1
		_fly_t[i] = 0.0
		_fly_from[i] = piece.global_position
		started += 1
	return started


func _burst(pos: Vector3) -> void:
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
	var angle: float = _rng.randf_range(0.0, TAU)
	_vel[i] = Vector3(cos(angle) * side, _rng.randf_range(float(Config.CARRY["pop_up_min"]), float(Config.CARRY["pop_up_max"])), sin(angle) * side)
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
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	pieces[i].scale = Vector3(meat_scale, meat_scale, meat_scale)
