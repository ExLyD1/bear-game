extends Node3D
## Magnet pickup and the carry count. The swaying stack is F3.3. SPEC 6.5 and 11.

const Words := preload("res://src/ui/strings.gd")

@export var player_path: NodePath = NodePath("../Player")
@export var pool_path: NodePath = NodePath("../MeatPool")

var carried: int = 0

var _player: Node3D = null
var _pool: Node = null
var _tag: Label3D = null
var _bob: float = 0.0


func _ready() -> void:
	_player = get_node_or_null(player_path) as Node3D
	_pool = get_node_or_null(pool_path)
	_tag = Label3D.new()
	_tag.name = "CarryTag"
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = int(Config.CARRY["tag_font"])
	_tag.outline_size = int(Config.CARRY["tag_outline"])
	_tag.pixel_size = float(Config.CARRY["tag_pixel"])
	_tag.modulate = Color("#fff6e8")
	_tag.outline_modulate = Color("#1b2430")
	_tag.no_depth_test = true
	_tag.visible = false
	add_child(_tag)
	Events.capacity_changed.connect(_on_capacity_changed)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if _player == null or _pool == null:
		return
	_bob += delta * float(Config.CARRY["tag_bob_speed"])
	var target: Vector3 = _player.global_position + Vector3(0.0, float(Config.CARRY["back_height"]), 0.0)
	_pool.set("flight_target", target)
	# Count landings before starting more flights. A landing clears the flying
	# flag in the same step, so the other order would open a slot too early.
	var arrived: int = int(_pool.call("take_arrivals"))
	if arrived > 0:
		carried += arrived
		Events.meat_collected.emit(carried)
		Events.stack_changed.emit(carried, GameState.capacity)
		if carried >= GameState.capacity:
			Events.stack_full.emit()
	var room: int = GameState.capacity - carried - int(_pool.call("flying_count"))
	if room > 0:
		_pool.call("begin_pickups", _player.global_position, room)
	_update_tag()


func _update_tag() -> void:
	if _tag == null or _player == null:
		return
	var full: bool = carried >= GameState.capacity
	_tag.visible = carried > 0
	if full:
		_tag.text = Words.FULL
	else:
		_tag.text = "%d/%d" % [carried, GameState.capacity]
	var height: float = float(Config.CARRY["tag_height"]) + sin(_bob) * float(Config.CARRY["tag_bob"])
	_tag.global_position = _player.global_position + Vector3(0.0, height, 0.0)


func _on_capacity_changed(_cur: int, _max_value: int) -> void:
	Events.stack_changed.emit(carried, GameState.capacity)
