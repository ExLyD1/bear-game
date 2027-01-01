extends Node3D
## Drop zone. Standing in it pours the stack into the fire. SPEC 6.6.

@export var player_path: NodePath = NodePath("../Player")
@export var carry_path: NodePath = NodePath("../Carry")
@export var fire_path: NodePath = NodePath("../Fire1")

var _player: Node3D = null
var _carry: Node = null
var _fire: Node = null
var _wait: float = 0.0
var _poured: int = 0
var _bits: Array[Node3D] = []
var _fly_t: PackedFloat32Array = PackedFloat32Array()
var _fly_from: PackedVector3Array = PackedVector3Array()
var _flying: PackedByteArray = PackedByteArray()
var _in_air: int = 0


func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_carry = get_node_or_null(carry_path)
	_fire = get_node_or_null(fire_path)
	_build_pool()


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if _player == null or _carry == null or _fire == null:
		return
	_step_flights(delta)
	if not _in_zone():
		_poured = 0
		_wait = 0.0
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if int(_carry.get("carried")) <= 0:
		return
	if not bool(_fire.call("can_accept", _in_air)):
		return
	var from: Vector3 = _carry.call("stack_top")
	if not bool(_carry.call("take_one")):
		return
	_launch(from)
	_poured += 1
	var slow: float = float(Config.COOKING["deposit_slow"])
	var fast: float = float(Config.COOKING["deposit_fast"])
	var span: float = maxf(float(GameState.capacity), 1.0)
	var t: float = clampf(float(_poured) / span, 0.0, 1.0)
	var pace: float = clampf(float(Config.COOKING["deposit_total"]) / span, fast, slow)
	_wait = maxf(pace * lerpf(1.2, 0.8, t), fast)


func _in_zone() -> bool:
	var zone: Vector3 = Config.MAP["drop_zone"]
	var dx: float = _player.global_position.x - zone.x
	var dz: float = _player.global_position.z - zone.z
	var radius: float = float(Config.MAP["drop_radius"])
	return dx * dx + dz * dz <= radius * radius


func _build_pool() -> void:
	var packed: PackedScene = load("res://assets/models/meat.glb") as PackedScene
	if packed == null:
		return
	var count: int = int(Config.COOKING["deposit_pool"])
	_fly_t.resize(count)
	_fly_from.resize(count)
	_flying.resize(count)
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	for i: int in count:
		var piece: Node3D = packed.instantiate() as Node3D
		piece.name = "Pour_%d" % i
		piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
		add_child(piece)
		_set_shown(piece, false)
		_bits.append(piece)
		_flying[i] = 0


func _launch(from: Vector3) -> void:
	for i: int in _bits.size():
		if _flying[i] == 1:
			continue
		_flying[i] = 1
		_in_air += 1
		_fly_t[i] = 0.0
		_fly_from[i] = from - Vector3(0.0, float(Config.CARRY["stack_piece_h"]), 0.0)
		_set_shown(_bits[i], true)
		_bits[i].global_position = _fly_from[i]
		return
	# Pool is busy: the piece still counts, it just skips the arc.
	_fire.call("add_raw")
	Events.meat_deposited.emit(1)


func _step_flights(delta: float) -> void:
	var flight: float = float(Config.COOKING["deposit_flight"])
	var target: Vector3 = _fire.global_position + Vector3(float(Config.COOKING["rack_offset_x"]), float(Config.COOKING["pour_y"]), float(Config.COOKING["rack_z"]))
	for i: int in _bits.size():
		if _flying[i] == 0:
			continue
		_fly_t[i] += delta
		var u: float = clampf(_fly_t[i] / flight, 0.0, 1.0)
		var pos: Vector3 = _fly_from[i].lerp(target, u)
		pos.y += sin(u * PI) * float(Config.COOKING["deposit_arc"])
		# Rise first, then slide left onto the tray, so the steak clears the hunter's hood.
		pos.x -= sin(u * PI) * 0.55
		pos.z -= sin(u * PI) * 0.35
		_bits[i].global_position = pos
		_bits[i].rotation.y = u * PI
		if u >= 1.0:
			_flying[i] = 0
			_in_air -= 1
			_set_shown(_bits[i], false)
			_fire.call("add_raw")
			_fire.call("flare")
			Events.meat_deposited.emit(1)


## Drop the mesh when a steak is hidden. The software renderer can keep drawing
## an imported steak after visibility is turned off.
func _set_shown(piece: Node3D, shown: bool) -> void:
	piece.visible = shown
	for child: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = child as MeshInstance3D
		mesh.visible = shown
		if shown:
			if mesh.mesh == null and mesh.has_meta("held_mesh"):
				mesh.mesh = mesh.get_meta("held_mesh") as Mesh
		else:
			if mesh.mesh != null:
				mesh.set_meta("held_mesh", mesh.mesh)
			mesh.mesh = null
	if not shown:
		piece.position = Vector3(0.0, float(Config.CARRY["hide_y"]), 0.0)
