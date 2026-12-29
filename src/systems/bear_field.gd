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


func _on_bear_hit(_bear: Node3D, pos: Vector3) -> void:
	var puff_at: Vector3 = pos
	var toward := Vector3.ZERO
	if _player != null:
		toward = Vector3(_player.global_position.x - pos.x, 0.0, _player.global_position.z - pos.z)
		if toward.length() > 0.05:
			puff_at += toward.normalized() * float(Config.BEARS["hit_puff_pull"])
	var scale: float = float(Config.BEARS["hit_puff_scale"])
	var height: float = float(Config.BEARS["hit_puff_height"])
	var spread: float = float(Config.BEARS["hit_puff_spread"])
	var count: int = int(Config.BEARS["hit_puff_count"])
	_burst(puff_at, scale, height)
	if count <= 1:
		return
	var side := Vector3(-toward.z, 0.0, toward.x)
	if side.length() <= 0.05:
		side = Vector3.RIGHT
	else:
		side = side.normalized()
	_burst(puff_at + side * spread, scale * 0.78, height + 0.16)
	if count >= 3:
		_burst(puff_at - side * spread * 0.85, scale * 0.70, height - 0.08)


func _on_bear_died(pos: Vector3) -> void:
	var scale: float = float(Config.BEARS["hit_puff_scale"])
	_burst(pos, scale * 0.92, 0.72)
	_burst(pos + Vector3(0.42, 0.0, 0.18), scale * 0.74, 0.96)
	_burst(pos + Vector3(-0.36, 0.0, -0.22), scale * 0.70, 0.58)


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
	var gap: float = float(Config.BEARS["spawn_gap"])
	for i: int in count:
		var bear: Node3D = packed.instantiate() as Node3D
		bear.name = "Bear_%d" % i
		bear.set_script(load("res://src/systems/bear.gd"))
		add_child(bear)
		bear.global_position = _grid_spot(i, count)
		bear.setup(1000 + i * 17, _min, _max, _player)
		bears.append(bear)
		Events.bear_spawned.emit("polar", bear.global_position)


func _grid_spot(index: int, count: int) -> Vector3:
	var col: int = index % 3
	var row: int = index / 3
	var x: float = lerpf(_min.x + 1.6, _max.x - 1.6, float(col) / 2.0)
	var z: float = lerpf(_min.z + 1.4, _max.z - 1.4, float(row) / float(maxi((count - 1) / 3, 1)))
	x += _rng.randf_range(-0.35, 0.35)
	z += _rng.randf_range(-0.25, 0.25)
	return Vector3(x, 0.0, z)


func _free_spot(gap: float) -> Vector3:
	for _attempt: int in 24:
		var spot := Vector3(
			_rng.randf_range(_min.x + 1.0, _max.x - 1.0),
			0.0,
			_rng.randf_range(_min.z + 1.0, _max.z - 1.0)
		)
		if _clear_of_bears(spot, gap):
			return spot
	return Vector3((_min.x + _max.x) * 0.5, 0.0, (_min.z + _max.z) * 0.5)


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
	var grace: float = float(Config.BEARS["min_living_grace"])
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
	var spot: Vector3 = _free_spot(float(Config.BEARS["spawn_gap"]))
	_burst(spot, float(Config.BEARS["respawn_puff_scale"]))
	bear.begin_climb(spot)
	bear.respawn_left = 0.0
	Events.bear_spawned.emit("polar", spot)


func _build_puffs() -> void:
	var count: int = int(Config.BEARS["puff_pool"])
	_puff_age.resize(count)
	_puff_pos.resize(count)
	_puff_scale.resize(count)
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
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
	_write_puff(i, 0.95 * scale)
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
		var grow: float = lerpf(0.95, 1.45, t) * (1.0 - t * 0.18) * _puff_scale[i]
		_write_puff(i, grow)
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
