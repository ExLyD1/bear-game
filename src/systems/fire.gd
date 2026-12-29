extends Node3D
## First campfire. Holds raw meat until cooking starts in F4.1. SPEC 6.6.

var raw: int = 0

var _rack: Array[Node3D] = []
var _flare: float = 0.0


func _ready() -> void:
	var packed: PackedScene = load("res://assets/models/meat.glb") as PackedScene
	if packed == null:
		return
	var shown: int = int(Config.COOKING["rack_shown"])
	var meat_scale: float = float(Config.COOKING["rack_piece_scale"])
	for i: int in shown:
		var piece: Node3D = packed.instantiate() as Node3D
		piece.name = "Raw_%d" % i
		piece.visible = false
		piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
		add_child(piece)
		_rack.append(piece)


func _process(delta: float) -> void:
	if _flare <= 0.0:
		scale = Vector3.ONE
		return
	_flare = maxf(_flare - delta, 0.0)
	var pulse: float = 1.0 + 0.28 * (_flare / 0.22)
	scale = Vector3(pulse, pulse, pulse)


func flare() -> void:
	_flare = 0.22


func can_accept() -> bool:
	return raw < int(Config.COOKING["raw_limit"])


func add_raw() -> void:
	if not can_accept():
		return
	raw += 1
	_show_rack()


func _show_rack() -> void:
	var shown: int = mini(raw, _rack.size())
	for i: int in _rack.size():
		var piece: Node3D = _rack[i]
		piece.visible = i < shown
		if piece.visible:
			piece.position = Vector3(float(Config.COOKING["rack_offset_x"]), 0.42 + float(i) * 0.10, 0.20)
