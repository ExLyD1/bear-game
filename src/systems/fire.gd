extends Node3D
## First campfire. Holds raw meat until cooking starts in F4.1. SPEC 6.6.

const Steak := preload("res://src/systems/steak.gd")

var raw: int = 0

var _rack: Array[Node3D] = []
var _flames: Array[MeshInstance3D] = []
var _flare: float = 0.0
var _time: float = 0.0
var _hop: PackedFloat32Array = PackedFloat32Array()
var _cook: float = 0.0


func _ready() -> void:
	_build_flames()
	if Steak.mesh() == null:
		return
	var meat_scale: float = float(Config.COOKING["rack_piece_scale"])
	for i: int in int(Config.COOKING["rack_shown"]):
		var piece: MeshInstance3D = Steak.make("Raw_%d" % i, meat_scale)
		add_child(piece)
		_set_shown(piece, false)
		_rack.append(piece)
		_hop.append(1.0)


func _build_flames() -> void:
	var outer := Color(str(Config.COOKING["flame_outer"]))
	var inner := Color(str(Config.COOKING["flame_inner"]))
	var r: float = float(Config.COOKING["flame_radius"])
	var y: float = float(Config.COOKING["flame_y"])
	_add_flame(Vector3(0.0, y, -r * 0.2), outer)
	_add_flame(Vector3(-r * 0.7, y, r * 0.15), outer)
	_add_flame(Vector3(r * 0.65, y, r * 0.1), outer)
	_add_flame(Vector3(-r * 0.15, y, r * 0.45), inner)
	_add_flame(Vector3(r * 0.25, y, -r * 0.35), inner)
	_add_flame(Vector3(0.0, y, r * 0.05), inner)


func _add_flame(at: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.04
	mesh.bottom_radius = 0.42
	mesh.height = 1.0
	mesh.radial_segments = 7
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	var flame := MeshInstance3D.new()
	flame.name = "Flame_%d" % _flames.size()
	flame.mesh = mesh
	flame.material_override = mat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = at
	add_child(flame)
	_flames.append(flame)


func _process(delta: float) -> void:
	_step_burn(delta)
	_step_hops(delta)
	_time += delta * float(Config.COOKING["flame_speed"])
	_flare = maxf(_flare - delta, 0.0)
	var grow: float = 1.0 + float(Config.COOKING["flare_grow"]) * (_flare / float(Config.COOKING["flare_time"]))
	var flicker: float = float(Config.COOKING["flame_flicker"])
	var y: float = float(Config.COOKING["flame_y"])
	for i: int in _flames.size():
		var share: float = 1.0 if i < 3 else 0.62
		var wave: float = sin(_time + float(i) * 1.9) + 0.5 * sin(_time * 1.7 + float(i))
		var h: float = float(Config.COOKING["flame_height"]) * share * grow * (1.0 + flicker * wave)
		var r: float = float(Config.COOKING["flame_radius"]) * (0.55 + 0.45 * share) * (1.0 + (grow - 1.0) * 0.5)
		var flame: MeshInstance3D = _flames[i]
		flame.scale = Vector3(r * 2.2, h, r * 2.2)
		flame.position.y = y + h * 0.42
		flame.rotation.z = wave * flicker * 0.55
		flame.rotation.x = wave * flicker * 0.25


func flare() -> void:
	_flare = float(Config.COOKING["flare_time"])


## `reserved` counts pieces already flying here, so none arrives to a full fire.
func can_accept(reserved: int = 0) -> bool:
	return raw + reserved < int(Config.COOKING["raw_limit"])


func add_raw() -> void:
	if not can_accept():
		return
	raw += 1
	var slot: int = mini(raw, _rack.size()) - 1
	if slot >= 0:
		_hop[slot] = 0.0
		_set_shown(_rack[slot], true)
		_place(slot)


## Until F4.1 cooking, the fire slowly burns raw meat so the carry loop never stalls.
func _step_burn(delta: float) -> void:
	if raw <= int(Config.COOKING["standin_keep"]):
		_cook = 0.0
		return
	_cook += delta
	var pace: float = float(Config.COOKING["standin_cook"])
	if pace <= 0.0 or _cook < pace:
		return
	_cook -= pace
	raw -= 1
	_refresh_rack()
	flare()


func _refresh_rack() -> void:
	for i: int in _rack.size():
		var show: bool = i < raw
		_set_shown(_rack[i], show)
		if show:
			_hop[i] = 1.0
			_place(i)


func _step_hops(delta: float) -> void:
	for i: int in _rack.size():
		if _hop[i] < 1.0:
			_hop[i] = minf(_hop[i] + delta / float(Config.COOKING["hop_time"]), 1.0)
			_place(i)


## Each piece hops onto the tray beside the fire. Columns keep a full queue readable.
func _place(i: int) -> void:
	var cols: int = maxi(int(Config.COOKING["rack_cols"]), 1)
	var col: int = i % cols
	var row: int = int(i / cols)
	var rest := Vector3(
		float(Config.COOKING["rack_offset_x"]) + (float(col) - float(cols - 1) * 0.5) * float(Config.COOKING["rack_col_gap"]),
		float(Config.COOKING["rack_y"]) + float(row) * float(Config.COOKING["rack_gap"]),
		float(Config.COOKING["rack_z"])
	)
	var u: float = _hop[i]
	var at: Vector3 = Vector3(float(Config.COOKING["rack_offset_x"]), float(Config.COOKING["pour_y"]), float(Config.COOKING["rack_z"])).lerp(rest, u)
	at.y += sin(u * PI) * float(Config.COOKING["hop_height"])
	_rack[i].position = at
	_rack[i].rotation.y = float(i % 3 - 1) * 0.3


func _set_shown(piece: Node3D, shown: bool) -> void:
	piece.visible = shown
	var drawn: MeshInstance3D = piece as MeshInstance3D
	if drawn != null:
		drawn.mesh = Steak.mesh() if shown else null
	if not shown:
		piece.position = Vector3(0.0, float(Config.CARRY["hide_y"]), 0.0)
