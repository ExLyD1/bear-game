extends Node3D
## Loose meat. Pieces are created once and reused. SPEC 6.5 and 9.2.

var pieces: Array[Node3D] = []

var _vel: PackedVector3Array = PackedVector3Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _bounces: PackedInt32Array = PackedInt32Array()
var _live: PackedByteArray = PackedByteArray()
var _rng := RandomNumberGenerator.new()
var _cursor: int = 0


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
		if _age[i] >= lifetime:
			_hide(i)
			continue
		var piece: Node3D = pieces[i]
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
	for i: int in count:
		var piece: Node3D = packed.instantiate() as Node3D
		piece.name = "Meat_%d" % i
		piece.visible = false
		var meat_scale: float = float(Config.CARRY["piece_scale"])
		piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
		add_child(piece)
		pieces.append(piece)
		_live[i] = 0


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
	Events.meat_spawned.emit(piece)


func _hide(i: int) -> void:
	_live[i] = 0
	pieces[i].visible = false
	_vel[i] = Vector3.ZERO
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	pieces[i].scale = Vector3(meat_scale, meat_scale, meat_scale)
