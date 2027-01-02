extends Node3D
## Field A pool. Bears and snow puffs are created once at load and reused. SPEC 6.4 and 9.2.

@export var player_path: NodePath = NodePath("../Player")

var bears: Array[Node3D] = []

var _player: Node3D = null
var _rng := RandomNumberGenerator.new()
var _min := Vector3.ZERO
var _max := Vector3.ZERO
var _low_for: float = 0.0
var _puff_age: PackedFloat32Array = PackedFloat32Array()
var _puff_pos: PackedVector3Array = PackedVector3Array()
var _puff_vel: PackedVector3Array = PackedVector3Array()
var _puff_scale: PackedFloat32Array = PackedFloat32Array()
var _puff_buf: PackedFloat32Array = PackedFloat32Array()
var _puffs: MultiMesh = null
var _puff_cursor: int = 0


func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_rng.seed = 2202
	_min = Vector3(float(Config.MAP["field_a_min_x"]), 0.0, float(Config.MAP["field_a_min_z"]))
	_max = Vector3(float(Config.MAP["field_a_max_x"]), 0.0, float(Config.MAP["field_a_max_z"]))
	_build_puffs()
	_spawn_pool()
	Events.bear_hit.connect(_on_bear_hit)
	Events.bear_died.connect(_on_bear_died)
	Events.stack_changed.connect(_on_stack_changed)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_step_respawns(delta)
	_step_floor(delta)
	for bear: Node3D in bears:
		bear.step(delta, bears)
	_step_puffs(delta)


func living_count() -> int:
	var n: int = 0
	for bear: Node3D in bears:
		if bear.alive:
			n += 1
	return n


func _on_stack_changed(count: int, capacity: int) -> void:
	for bear: Node3D in bears:
		bear.curious = count < capacity


func _on_bear_hit(_bear: Node3D, pos: Vector3) -> void:
	var puff_at: Vector3 = pos
	if _player != null:
		var toward := Vector3(_player.global_position.x - pos.x, 0.0, _player.global_position.z - pos.z)
		puff_at += toward.normalized() * float(Config.BEARS["hit_puff_pull"])
	_spray(puff_at, int(Config.BEARS["hit_puff_count"]), float(Config.BEARS["hit_puff_scale"]),
		float(Config.BEARS["hit_puff_height"]), float(Config.BEARS["puff_speed"]))


func _on_bear_died(pos: Vector3) -> void:
	# Snow rolls outward along the ground and leaves the body in view.
	_spray(pos, int(Config.BEARS["death_puff_count"]), float(Config.BEARS["death_puff_scale"]),
		0.3, float(Config.BEARS["death_puff_speed"]), 0.1)


func _spray(at: Vector3, count: int, size: float, height: float, speed: float, lift: float = 0.4) -> void:
	var start: float = _rng.randf() * TAU
	for n: int in count:
		var angle: float = start + TAU * float(n) / float(count)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var i: int = _puff_cursor
		_burst(at + out * float(Config.BEARS["hit_puff_spread"]) * (1.0 + float(count) / 5.0), size, height + _rng.randf_range(0.0, 0.3))
		_puff_vel[i] = out * speed + Vector3.UP * speed * lift


func kill_bear(bear: Node3D) -> void:
	if not bear.alive:
		return
	var pos: Vector3 = bear.global_position
	bear.kill()
	bear.respawn_left = _rng.randf_range(float(Config.BEARS["respawn_min"]), float(Config.BEARS["respawn_max"]))
	Events.bear_died.emit(pos)


func _spawn_pool() -> void:
	var packed: PackedScene = load("res://assets/models/bear.glb") as PackedScene
	if packed == null:
		push_error("bear_field.gd: bear.glb is missing")
		return
	var count: int = int(Config.BEARS["field_a_count"])
	for i: int in count:
		var bear: Node3D = packed.instantiate() as Node3D
		bear.name = "Bear_%d" % i
		bear.set_script(load("res://src/systems/bear.gd"))
		add_child(bear)
		bear.global_position = _grid_spot(i, count)
		bear.setup(1000 + i * 17, _min, _max, _player)
		bears.append(bear)
		Events.bear_spawned.emit("polar", bear.global_position)
	var size: int = int(Config.BEARS["group_size"])
	for g: int in range(0, bears.size(), size):
		var members: Array[Node3D] = bears.slice(g, g + size)
		for bear: Node3D in members:
			bear.group = members
			bear.home = _group_home(g / size)


## Two packs: one near the gate, one deeper on the other side.
func _group_home(g: int) -> Vector3:
	var mid: Vector3 = (_min + _max) * 0.5
	var half: Vector3 = (_max - _min) * 0.5
	if g == 0:
		return Vector3(mid.x - half.x * 0.25, 0.0, mid.z + half.z * 0.45)
	return Vector3(mid.x + half.x * (0.45 if g % 2 == 1 else -0.5), 0.0, mid.z - half.z * 0.4)


func _grid_spot(index: int, _count: int) -> Vector3:
	var size: int = int(Config.BEARS["group_size"])
	var angle: float = float(index % size) * TAU / float(size)
	return _group_home(index / size) + Vector3(cos(angle), 0.0, sin(angle)) * float(Config.BEARS["pair_spread"]) * 0.65


func _free_spot(gap: float, near: Vector3) -> Vector3:
	var best: Vector3 = near
	var best_d: float = -1.0
	for attempt: int in 32:
		var spot := Vector3(
			_rng.randf_range(_min.x + 1.0, _max.x - 1.0),
			0.0,
			_rng.randf_range(_min.z + 1.0, _max.z - 1.0)
		)
		if attempt < 16:
			spot = near + Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-2.5, 2.5))
			spot.x = clampf(spot.x, _min.x, _max.x)
			spot.z = clampf(spot.z, _min.z, _max.z)
		var d: float = 99.0 if _player == null else spot.distance_to(_player.global_position)
		if d > float(Config.MAP["bear_look_range"]) and _clear_of_bears(spot, gap):
			return spot
		if d > best_d:
			best_d = d
			best = spot
	return best


func _clear_of_bears(spot: Vector3, gap: float) -> bool:
	for bear: Node3D in bears:
		if not bear.alive:
			continue
		var dx: float = spot.x - bear.global_position.x
		var dz: float = spot.z - bear.global_position.z
		if dx * dx + dz * dz < gap * gap:
			return false
	return true


func _step_respawns(delta: float) -> void:
	for bear: Node3D in bears:
		if bear.alive:
			continue
		bear.respawn_left -= delta
		if bear.respawn_left <= 0.0:
			_return_bear(bear)


func _step_floor(delta: float) -> void:
	var floor_n: int = int(Config.BEARS["min_living"])
	if living_count() >= floor_n:
		_low_for = 0.0
		return
	_low_for += delta
	var grace: float = 0.15 if living_count() == 0 else float(Config.BEARS["min_living_grace"])
	if _low_for < grace:
		return
	for bear: Node3D in bears:
		if bear.alive:
			continue
		_return_bear(bear)
		if living_count() >= floor_n:
			_low_for = 0.0
			return


func _return_bear(bear: Node3D) -> void:
	var near: Vector3 = bear.home
	for mate: Node3D in bear.group:
		if mate.alive:
			near = mate.global_position
			break
	var spot: Vector3 = _free_spot(float(Config.BEARS["spawn_gap"]), near)
	_spray(spot, int(Config.BEARS["death_puff_count"]), float(Config.BEARS["respawn_puff_scale"]), 0.3, float(Config.BEARS["puff_speed"]), 0.15)
	bear.begin_climb(spot)
	bear.respawn_left = 0.0
	Events.bear_spawned.emit("polar", spot)


func _build_puffs() -> void:
	var count: int = int(Config.BEARS["puff_pool"])
	_puff_age.resize(count)
	_puff_pos.resize(count)
	_puff_scale.resize(count)
	_puff_vel.resize(count)
	_puff_buf.resize(count * 12)
	for i: int in count:
		_puff_age[i] = -1.0
		_hide_puff(i)
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 0.50
	mesh.radial_segments = 8
	mesh.rings = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	mm.buffer = _puff_buf
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(str(Config.BEARS["hit_puff_color"]))
	mat.roughness = 1.0
	var inst := MultiMeshInstance3D.new()
	inst.name = "RespawnPuffs"
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	_puffs = mm


func clear_puffs() -> void:
	for i: int in _puff_age.size():
		_puff_age[i] = -1.0
		_hide_puff(i)
	if _puffs != null:
		_puffs.buffer = _puff_buf


func _burst(at: Vector3, scale: float, height: float = -1.0) -> void:
	var i: int = _puff_cursor
	_puff_cursor = (_puff_cursor + 1) % _puff_age.size()
	_puff_age[i] = 0.0
	_puff_scale[i] = scale
	var y: float = height if height >= 0.0 else 0.46 + 0.42 * scale
	_puff_pos[i] = Vector3(at.x, y, at.z)
	_puff_vel[i] = Vector3.UP * 0.6
	_write_puff(i, scale)
	if _puffs != null:
		_puffs.buffer = _puff_buf


func _step_puffs(delta: float) -> void:
	var life: float = float(Config.BEARS["puff_life"])
	for i: int in _puff_age.size():
		if _puff_age[i] < 0.0:
			continue
		_puff_age[i] += delta
		var t: float = _puff_age[i] / life
		if t >= 1.0:
			_puff_age[i] = -1.0
			_hide_puff(i)
			continue
		_puff_pos[i] += _puff_vel[i] * delta * (1.0 - t)
		_write_puff(i, (1.0 - t * t) * (1.0 + t) * _puff_scale[i])
	if _puffs != null:
		_puffs.buffer = _puff_buf


func _write_puff(i: int, grow: float) -> void:
	var o: int = i * 12
	var p: Vector3 = _puff_pos[i]
	_puff_buf[o] = grow
	_puff_buf[o + 1] = 0.0
	_puff_buf[o + 2] = 0.0
	_puff_buf[o + 3] = p.x
	_puff_buf[o + 4] = 0.0
	_puff_buf[o + 5] = grow
	_puff_buf[o + 6] = 0.0
	_puff_buf[o + 7] = p.y
	_puff_buf[o + 8] = 0.0
	_puff_buf[o + 9] = 0.0
	_puff_buf[o + 10] = grow
	_puff_buf[o + 11] = p.z


func _hide_puff(i: int) -> void:
	var o: int = i * 12
	for k: int in 12:
		_puff_buf[o + k] = 0.0
