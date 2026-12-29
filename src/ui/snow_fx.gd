extends Node3D
## Footprints, running puffs and falling snow. Pools only: no instantiate in play.
## Numbers live in Config.SNOW. The node sits at the world origin so its
## MultiMeshes are already in world space.

var prints_laid: int = 0

var _player: CharacterBody3D = null
var _prints: MultiMesh = null
var _puffs: MultiMesh = null
var _flakes: MultiMesh = null
var _print_age: PackedFloat32Array = PackedFloat32Array()
var _print_pos: PackedVector3Array = PackedVector3Array()
var _print_yaw: PackedFloat32Array = PackedFloat32Array()
var _puff_age: PackedFloat32Array = PackedFloat32Array()
var _puff_pos: PackedVector3Array = PackedVector3Array()
var _flake_pos: PackedVector3Array = PackedVector3Array()
var _print_buf: PackedFloat32Array = PackedFloat32Array()
var _puff_buf: PackedFloat32Array = PackedFloat32Array()
var _flake_buf: PackedFloat32Array = PackedFloat32Array()
var _cursor: int = 0
var _puff_cursor: int = 0
var _travel: float = 0.0
var _side: float = 1.0
var _puff_wait: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_player = get_parent().get_node_or_null("Player") as CharacterBody3D
	if _player == null:
		push_error("snow_fx.gd: Player is missing")
		set_process(false)
		return
	_rng.seed = 1606
	_build_pools()


func _process(delta: float) -> void:
	_step_prints(delta)
	_step_puffs(delta)
	_step_flakes(delta)


func _build_pools() -> void:
	var nprints: int = int(Config.SNOW["footprint_count"])
	var npuffs: int = int(Config.SNOW["puff_count"])
	var nflakes: int = int(Config.SNOW["flake_count"])
	_print_age.resize(nprints)
	_print_pos.resize(nprints)
	_print_yaw.resize(nprints)
	_print_buf.resize(nprints * 12)
	_puff_age.resize(npuffs)
	_puff_pos.resize(npuffs)
	_puff_buf.resize(npuffs * 12)
	_flake_pos.resize(nflakes)
	_flake_buf.resize(nflakes * 12)
	for i: int in nprints:
		_print_age[i] = -1.0
		_hide_slot(_print_buf, i)
	for i: int in npuffs:
		_puff_age[i] = -1.0
		_hide_slot(_puff_buf, i)
	for i: int in nflakes:
		_flake_pos[i] = _random_flake()
	var print_mesh := BoxMesh.new()
	print_mesh.size = Vector3(
		float(Config.SNOW["footprint_width"]),
		float(Config.SNOW["footprint_height"]),
		float(Config.SNOW["footprint_length"])
	)
	_prints = _add_pool("Footprints", print_mesh, Color(str(Config.SNOW["footprint_color"])), _print_buf)
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.22
	puff_mesh.height = 0.28
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 2
	_puffs = _add_pool("Puffs", puff_mesh, Color("#e7f0f6"), _puff_buf)
	var flake_mesh := SphereMesh.new()
	flake_mesh.radius = 0.06
	flake_mesh.height = 0.1
	flake_mesh.radial_segments = 6
	flake_mesh.rings = 3
	_flakes = _add_pool("Flakes", flake_mesh, Color("#f4f8fb"), _flake_buf)


func _add_pool(pool_name: String, mesh: Mesh, color: Color, buf: PackedFloat32Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = int(buf.size() / 12)
	mm.buffer = buf
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	var inst := MultiMeshInstance3D.new()
	inst.name = pool_name
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return mm


func _step_prints(delta: float) -> void:
	var life: float = float(Config.SNOW["footprint_life"])
	var speed: float = Vector2(_player.velocity.x, _player.velocity.z).length()
	if _on_earth():
		speed = 0.0
	if speed > float(Config.SNOW["move_threshold"]):
		_travel += speed * delta
		var spacing: float = float(Config.SNOW["footprint_spacing"])
		if _travel >= spacing:
			_travel = 0.0
			_drop_print()
	for i: int in _print_age.size():
		if _print_age[i] < 0.0:
			continue
		_print_age[i] += delta
		var fade: float = 1.0 - clampf(_print_age[i] / life, 0.0, 1.0)
		if fade <= 0.0:
			_print_age[i] = -1.0
			_hide_slot(_print_buf, i)
			continue
		_write_flat(_print_buf, i, _print_pos[i], _print_yaw[i], fade)
	_prints.buffer = _print_buf


func _on_earth() -> bool:
	var p: Vector3 = _player.global_position
	return p.z > float(Config.MAP["camp_min_z"]) and p.z < float(Config.MAP["camp_max_z"]) \
		and p.x > float(Config.MAP["camp_min_x"]) and p.x < float(Config.MAP["camp_max_x"])


func _drop_print() -> void:
	var forward := Vector3(sin(_player.rotation.y), 0.0, cos(_player.rotation.y))
	var right := Vector3(forward.z, 0.0, -forward.x)
	var pos: Vector3 = _player.global_position + right * _side * 0.28 - forward * 0.05
	pos.y = 0.055
	_side = -_side
	var i: int = _cursor
	_cursor = (_cursor + 1) % _print_age.size()
	_print_age[i] = 0.0
	_print_pos[i] = pos
	_print_yaw[i] = _player.rotation.y
	prints_laid += 1


func _step_puffs(delta: float) -> void:
	var life: float = float(Config.SNOW["puff_life"])
	var speed: float = Vector2(_player.velocity.x, _player.velocity.z).length()
	_puff_wait -= delta
	if speed > float(Config.SNOW["move_threshold"]) and _puff_wait <= 0.0 and not _on_earth():
		_puff_wait = 0.08
		var i: int = _puff_cursor
		_puff_cursor = (_puff_cursor + 1) % _puff_age.size()
		_puff_age[i] = 0.0
		_puff_pos[i] = _player.global_position + Vector3(0.0, 0.06, 0.0)
	for i: int in _puff_age.size():
		if _puff_age[i] < 0.0:
			continue
		_puff_age[i] += delta
		var t: float = clampf(_puff_age[i] / life, 0.0, 1.0)
		if t >= 1.0:
			_puff_age[i] = -1.0
			_hide_slot(_puff_buf, i)
			continue
		var pos: Vector3 = _puff_pos[i] + Vector3(0.0, t * 0.35, 0.0)
		var scale: float = 0.35 + t * 0.9
		_write_scale(_puff_buf, i, pos, scale * (1.0 - t))
	_puffs.buffer = _puff_buf


func _random_flake() -> Vector3:
	var box: float = float(Config.SNOW["flake_box"])
	var height: float = float(Config.SNOW["flake_height"])
	return _player.global_position + Vector3(
		_rng.randf_range(-box, box),
		_rng.randf_range(1.2, height),
		_rng.randf_range(-box - 2.0, float(Config.SNOW["flake_south"]))
	)


func _step_flakes(delta: float) -> void:
	var floor_y: float = 0.12
	var fall: float = float(Config.SNOW["flake_speed"]) * delta
	var box: float = float(Config.SNOW["flake_box"])
	var south: float = float(Config.SNOW["flake_south"])
	var here: Vector3 = _player.global_position
	for i: int in _flake_pos.size():
		var p: Vector3 = _flake_pos[i]
		p.y -= fall
		# Wrap around the hunter so the whole view keeps its snow while running.
		p.x = here.x + wrapf(p.x - here.x, -box, box)
		p.z = here.z + wrapf(p.z - here.z, -box - 2.0, south)
		if p.y < floor_y:
			p = _random_flake()
			p.y = float(Config.SNOW["flake_height"])
		_flake_pos[i] = p
		_write_scale(_flake_buf, i, p, 1.0)
	_flakes.buffer = _flake_buf


func _hide_slot(buf: PackedFloat32Array, index: int) -> void:
	_write_scale(buf, index, Vector3(0.0, -4.0, 0.0), 0.0)


func _write_flat(buf: PackedFloat32Array, index: int, pos: Vector3, yaw: float, fade: float) -> void:
	var c: float = cos(yaw) * fade
	var s: float = sin(yaw) * fade
	var o: int = index * 12
	buf[o + 0] = c
	buf[o + 1] = 0.0
	buf[o + 2] = s
	buf[o + 3] = pos.x
	buf[o + 4] = 0.0
	buf[o + 5] = 0.2 + fade * 0.8
	buf[o + 6] = 0.0
	buf[o + 7] = pos.y
	buf[o + 8] = -s
	buf[o + 9] = 0.0
	buf[o + 10] = c
	buf[o + 11] = pos.z


func _write_scale(buf: PackedFloat32Array, index: int, pos: Vector3, scale: float) -> void:
	var o: int = index * 12
	buf[o + 0] = scale
	buf[o + 1] = 0.0
	buf[o + 2] = 0.0
	buf[o + 3] = pos.x
	buf[o + 4] = 0.0
	buf[o + 5] = scale
	buf[o + 6] = 0.0
	buf[o + 7] = pos.y
	buf[o + 8] = 0.0
	buf[o + 9] = 0.0
	buf[o + 10] = scale
	buf[o + 11] = pos.z
