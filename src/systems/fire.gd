extends Node3D
## First campfire. Holds raw meat until cooking starts in F4.1. SPEC 6.6.

var raw: int = 0

var _rack: Array[Node3D] = []
var _flames: Array[MeshInstance3D] = []
var _flare: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_build_flames()
	var packed: PackedScene = load("res://assets/models/meat.glb") as PackedScene
	if packed == null:
		return
	var meat_scale: float = float(Config.COOKING["rack_piece_scale"])
	for i: int in int(Config.COOKING["rack_shown"]):
		var piece: Node3D = packed.instantiate() as Node3D
		piece.name = "Raw_%d" % i
		piece.visible = false
		piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
		add_child(piece)
		_rack.append(piece)


func _build_flames() -> void:
	var outer := Color(str(Config.COOKING["flame_outer"]))
	var inner := Color(str(Config.COOKING["flame_inner"]))
	var r: float = float(Config.COOKING["flame_radius"])
	var y: float = float(Config.COOKING["flame_y"])
	_add_flame(Vector3(0.0, y, -r * 0.3), outer)
	_add_flame(Vector3(-r * 0.6, y, r * 0.2), outer)
	_add_flame(Vector3(r * 0.6, y, r * 0.2), outer)
	_add_flame(Vector3(0.0, y, r * 0.55), inner)


func _add_flame(at: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame := MeshInstance3D.new()
	flame.name = "Flame_%d" % _flames.size()
	flame.mesh = mesh
	flame.material_override = mat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = at
	add_child(flame)
	_flames.append(flame)


func _process(delta: float) -> void:
	_time += delta * float(Config.COOKING["flame_speed"])
	_flare = maxf(_flare - delta, 0.0)
	var grow: float = 1.0 + float(Config.COOKING["flare_grow"]) * (_flare / float(Config.COOKING["flare_time"]))
	var flicker: float = float(Config.COOKING["flame_flicker"])
	var y: float = float(Config.COOKING["flame_y"])
	for i: int in _flames.size():
		var share: float = 1.0 if i == 0 else 0.68
		var wave: float = sin(_time + float(i) * 1.9) + 0.5 * sin(_time * 1.7 + float(i))
		var h: float = float(Config.COOKING["flame_height"]) * share * grow * (1.0 + flicker * wave)
		var r: float = float(Config.COOKING["flame_radius"]) * (0.4 + 0.6 * share) * (1.0 + (grow - 1.0) * 0.5)
		var flame: MeshInstance3D = _flames[i]
		flame.scale = Vector3(r, h, r)
		flame.position.y = y + h * 0.5
		flame.rotation.z = wave * flicker * 0.4


func flare() -> void:
	_flare = float(Config.COOKING["flare_time"])


func can_accept() -> bool:
	return raw < int(Config.COOKING["raw_limit"])


func add_raw() -> void:
	if not can_accept():
		return
	raw += 1
	_show_rack()


func _show_rack() -> void:
	var shown: int = mini(raw, _rack.size())
	var gap: float = float(Config.CARRY["stack_piece_h"]) * float(Config.COOKING["rack_piece_scale"]) / float(Config.CARRY["stack_scale"])
	for i: int in _rack.size():
		var piece: Node3D = _rack[i]
		piece.visible = i < shown
		if piece.visible:
			piece.position = Vector3(float(Config.COOKING["rack_offset_x"]), float(Config.COOKING["rack_y"]) + float(i) * gap, float(Config.COOKING["rack_z"]))
			piece.rotation.y = float(i % 3 - 1) * 0.3
