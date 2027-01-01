extends Node3D
## Slash arc, hit sparks, kill rings and health pips. Presentation only, driven by Events. SPEC 14.

@export var player_path: NodePath = NodePath("../Player")

var _player: Node3D = null
var _rng := RandomNumberGenerator.new()
var _slash: MeshInstance3D = null
var _slash_age: float = -1.0
var _sparks: MultiMesh = null
var _spark_buf := PackedFloat32Array()
var _spark_pos := PackedVector3Array()
var _spark_vel := PackedVector3Array()
var _spark_age := PackedFloat32Array()
var _cursor: int = 0
var _rings: Array[MeshInstance3D] = []
var _ring_age := PackedFloat32Array()
var _ring_cursor: int = 0
var _marked: Array[Node3D] = []
var _pips: MultiMesh = null
var _pip_buf := PackedFloat32Array()


func _ready() -> void:
	_rng.seed = 3505
	_player = get_node_or_null(player_path) as Node3D
	_build_slash()
	_build_sparks()
	_build_rings()
	_build_pips()
	Events.swing_started.connect(_on_swing)
	Events.bear_hit.connect(_on_hit)
	Events.bear_died.connect(_on_died)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_step_slash(delta)
	_step_sparks(delta)
	_step_rings(delta)
	_draw_pips()


func live_sparks() -> int:
	var n: int = 0
	for age: float in _spark_age:
		if age >= 0.0:
			n += 1
	return n


func _on_swing() -> void:
	_slash_age = -float(Config.FEEDBACK["slash_from"])


func _on_hit(bear: Node3D, pos: Vector3) -> void:
	var at: Vector3 = pos + Vector3.UP * float(Config.FEEDBACK["spark_height"])
	if _player != null:
		var toward: Vector3 = _player.global_position - pos
		toward.y = 0.0
		at += toward.normalized() * float(Config.FEEDBACK["spark_pull"])
	_emit(at, int(Config.FEEDBACK["spark_hit"]))
	for i: int in _marked.size():
		if _marked[i] == bear:
			return
	for i: int in _marked.size():
		if _marked[i] == null:
			_marked[i] = bear
			return


func _on_died(pos: Vector3) -> void:
	_emit(pos + Vector3.UP * float(Config.FEEDBACK["spark_height"]), int(Config.FEEDBACK["spark_death"]))
	var i: int = _ring_cursor
	_ring_cursor = (_ring_cursor + 1) % _rings.size()
	_ring_age[i] = 0.0
	_rings[i].position = Vector3(pos.x, 0.12, pos.z)
	_rings[i].visible = true
	_rings[i].scale = Vector3(0.3, 0.3, 0.3)


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _instance(node_name: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.mesh = mesh
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visible = false
	add_child(inst)
	return inst


func _pool(node_name: String, mesh: Mesh, count: int, colors: bool, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = count
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return mm


## A crescent lying flat, thick at the leading edge and thin at the tail.
func _build_slash() -> void:
	var inner: float = float(Config.FEEDBACK["slash_inner"])
	var outer: float = float(Config.FEEDBACK["slash_outer"])
	var span: float = deg_to_rad(float(Config.FEEDBACK["slash_span_deg"]))
	var verts := PackedVector3Array()
	var segments: int = 14
	for i: int in segments:
		var quad: Array[Vector3] = []
		for k: int in 2:
			var u: float = float(i + k) / float(segments)
			var a: float = span * (1.0 - u)
			var dir := Vector3(sin(a), 0.0, cos(a))
			quad.append(dir * outer)
			quad.append(dir * lerpf(outer, inner, sin(minf(u * 1.15, 1.0) * PI * 0.5) if u < 0.87 else lerpf(inner, outer, (u - 0.87) / 0.13)))
		for v: int in [0, 1, 2, 2, 1, 3]:
			verts.append(quad[v])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat: StandardMaterial3D = _material(Color(str(Config.FEEDBACK["slash_color"])))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash = _instance("Slash", mesh, mat)


func _step_slash(delta: float) -> void:
	if _player == null or _slash_age <= -1.0:
		return
	_slash_age += delta
	var t: float = _slash_age / float(Config.FEEDBACK["slash_time"])
	if t >= 1.0:
		_slash_age = -1.0
		_slash.visible = false
		return
	if t < 0.0:
		return
	# The spear travels from the hunter's +X side across to -X. These three
	# points repeat the keys of the swing clip in tools/blender/make_hunter.py.
	var sweep: float = deg_to_rad(float(Config.FEEDBACK["slash_sweep_deg"]))
	var start: float = deg_to_rad(float(Config.FEEDBACK["slash_start_deg"]))
	var to_hit: float = float(Config.COMBAT["damage_at"]) - float(Config.FEEDBACK["slash_from"])
	var contact: float = deg_to_rad(float(Config.FEEDBACK["slash_contact_deg"]))
	var lead: float = lerpf(start, contact, minf(_slash_age / to_hit, 1.0))
	if _slash_age > to_hit:
		var k: float = 1.0 - minf((_slash_age - to_hit) / float(Config.FEEDBACK["slash_follow"]), 1.0)
		lead = contact - sweep * (1.0 - k * k)
	var hand: float = float(_player.get("hand")) if _player.get("hand") != null else 1.0
	_slash.visible = true
	_slash.position = _player.global_position + Vector3.UP * float(Config.FEEDBACK["slash_height"]) + Vector3(sin(_player.rotation.y), 0.0, cos(_player.rotation.y)) * float(Config.FEEDBACK["slash_ahead"])
	_slash.rotation.y = _player.rotation.y + lead * hand
	(_slash.material_override as StandardMaterial3D).albedo_color.a = float(Config.FEEDBACK["slash_alpha"]) * (1.0 - t * t) * minf(t * 5.0, 1.0)
	var size: float = lerpf(0.9, 1.1, t)
	_slash.scale = Vector3(size * hand, 1.0, size)


func _build_sparks() -> void:
	var n: int = int(Config.FEEDBACK["spark_pool"])
	_spark_buf.resize(n * 12)
	_spark_buf.fill(0.0)
	_spark_pos.resize(n)
	_spark_vel.resize(n)
	_spark_age.resize(n)
	_spark_age.fill(-1.0)
	var mesh := BoxMesh.new()
	var size: float = float(Config.FEEDBACK["spark_size"])
	mesh.size = Vector3(size, size, size)
	_sparks = _pool("Sparks", mesh, n, false, _material(Color(str(Config.FEEDBACK["spark_color"]))))
	_sparks.buffer = _spark_buf


func _emit(at: Vector3, count: int) -> void:
	var speed: float = float(Config.FEEDBACK["spark_speed"])
	for n: int in count:
		var i: int = _cursor
		_cursor = (_cursor + 1) % _spark_age.size()
		var a: float = TAU * (float(n) + _rng.randf() * 0.6) / float(count)
		_spark_pos[i] = at
		_spark_vel[i] = Vector3(cos(a), _rng.randf_range(0.2, 1.0), sin(a)).normalized() * speed * _rng.randf_range(0.6, 1.2)
		_spark_age[i] = 0.0


func _step_sparks(delta: float) -> void:
	var life: float = float(Config.FEEDBACK["spark_life"])
	for i: int in _spark_age.size():
		if _spark_age[i] < 0.0:
			continue
		_spark_age[i] += delta
		var t: float = _spark_age[i] / life
		if t >= 1.0:
			_spark_age[i] = -1.0
			_write(_spark_buf, i * 12, Vector3.ZERO, 0.0, 0.0)
			continue
		_spark_pos[i] += _spark_vel[i] * delta * (1.0 - t * 0.7)
		_write(_spark_buf, i * 12, _spark_pos[i], 1.3 * (1.0 - t * t), t * 6.0 + float(i))
	_sparks.buffer = _spark_buf


func _build_rings() -> void:
	var n: int = int(Config.FEEDBACK["ring_pool"])
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.9
	mesh.outer_radius = 1.0
	mesh.rings = 20
	mesh.ring_segments = 4
	var mat: StandardMaterial3D = _material(Color(str(Config.FEEDBACK["ring_color"])))
	_ring_age.resize(n)
	_ring_age.fill(-1.0)
	for i: int in n:
		_rings.append(_instance("Ring_%d" % i, mesh, mat))


func _step_rings(delta: float) -> void:
	for i: int in _rings.size():
		if _ring_age[i] < 0.0:
			continue
		_ring_age[i] += delta
		var t: float = _ring_age[i] / float(Config.FEEDBACK["ring_time"])
		if t >= 1.0:
			_ring_age[i] = -1.0
			_rings[i].visible = false
			continue
		var r: float = lerpf(0.5, float(Config.FEEDBACK["ring_radius"]), 1.0 - (1.0 - t) * (1.0 - t))
		_rings[i].scale = Vector3(r, maxf(1.0 - t, 0.05) * 0.6, r)


func _build_pips() -> void:
	var bears: int = int(Config.BEARS["field_a_count"])
	var n: int = bears * int(Config.BEARS["polar_hp"])
	_marked.resize(bears)
	_pip_buf.resize(n * 16)
	_pip_buf.fill(0.0)
	var mesh := BoxMesh.new()
	var size: float = float(Config.FEEDBACK["pip_size"])
	mesh.size = Vector3(size, size * 0.7, size * 0.4)
	var mat: StandardMaterial3D = _material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.no_depth_test = true
	_pips = _pool("HealthPips", mesh, n, true, mat)
	_pips.buffer = _pip_buf


func _draw_pips() -> void:
	var per: int = int(Config.BEARS["polar_hp"])
	var gap: float = float(Config.FEEDBACK["pip_gap"])
	var up := Vector3.UP * float(Config.FEEDBACK["pip_height"])
	var on := Color(str(Config.FEEDBACK["pip_on"]))
	var off := Color(str(Config.FEEDBACK["pip_off"]))
	for b: int in _marked.size():
		var bear: Node3D = _marked[b]
		var hp: int = 0
		if bear != null:
			hp = int(bear.get("hp"))
			if hp <= 0 or hp >= per or not bool(bear.get("alive")):
				_marked[b] = null
				bear = null
		for k: int in per:
			var o: int = (b * per + k) * 16
			if bear == null:
				_write(_pip_buf, o, Vector3.ZERO, 0.0, 0.0)
				continue
			var x: float = (float(k) - float(per - 1) * 0.5) * gap
			_write(_pip_buf, o, bear.global_position + up + Vector3(x, 0.0, 0.0), 1.0, 0.0)
			var c: Color = on if k < hp else off
			_pip_buf[o + 12] = c.r
			_pip_buf[o + 13] = c.g
			_pip_buf[o + 14] = c.b
			_pip_buf[o + 15] = 1.0
	_pips.buffer = _pip_buf


func _write(buf: PackedFloat32Array, o: int, p: Vector3, s: float, yaw: float) -> void:
	var c: float = cos(yaw) * s
	var n: float = sin(yaw) * s
	buf[o] = c
	buf[o + 2] = n
	buf[o + 3] = p.x
	buf[o + 5] = s
	buf[o + 7] = p.y
	buf[o + 8] = -n
	buf[o + 10] = c
	buf[o + 11] = p.z
