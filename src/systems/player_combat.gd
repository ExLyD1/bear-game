extends Node
## Automatic area attack. The player keeps moving. SPEC 6.4, 8.3 and 9.4.

@export var field_path: NodePath = NodePath("../../BearField")

var swinging: bool = false
var swing_count: int = 0

var _player: CharacterBody3D = null
var _field: Node = null
var _anim: AnimationPlayer = null
var _cooldown: float = 0.0
var _elapsed: float = 0.0
var _struck: bool = false
var _target: Node3D = null
var _full: bool = false
var _pack_wait: float = 0.0
var _flank_wait: float = 0.0


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	_field = get_node_or_null(field_path)
	Events.stack_changed.connect(_on_stack_changed)
	if _player != null:
		_anim = _find_anim(_player.get_node_or_null("Hunter"))


func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if _player == null or _field == null:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if swinging:
		_elapsed += delta
		if not _struck and _target != null and _target.alive:
			_face_target(_target, delta)
		if not _struck and _elapsed >= float(Config.COMBAT["damage_at"]):
			_struck = true
			_resolve_hits()
		if _elapsed >= float(Config.COMBAT["swing_interval"]):
			swinging = false
			_player.set("swinging", false)
		return
	if _cooldown > 0.0 or _full:
		return
	if _meat_waiting():
		return
	if not _hunter_in_field():
		return
	var target: Node3D = _nearest_in_start_range()
	if target == null:
		_pack_wait = 0.0
		_flank_wait = 0.0
		return
	if not _beside(target):
		_flank_wait += delta
		if _flank_wait < float(Config.COMBAT["flank_wait"]):
			return
	_flank_wait = 0.0
	if _pack_still_closing(target):
		_pack_wait += delta
		if _pack_wait < 0.70:
			return
	_pack_wait = 0.0
	_begin_swing(target, delta)


## True when the hunter stands beside the bear, so the spear crosses it on screen.
func _beside(target: Node3D) -> bool:
	var dx: float = absf(target.global_position.x - _player.global_position.x)
	var dz: float = absf(target.global_position.z - _player.global_position.z)
	return dx >= float(Config.COMBAT["flank_side"]) and dz <= float(Config.COMBAT["flank_depth"])


func _begin_swing(target: Node3D, delta: float) -> void:
	swinging = true
	_target = target
	_struck = false
	_elapsed = 0.0
	_cooldown = float(Config.COMBAT["swing_interval"])
	swing_count += 1
	_player.set("swinging", true)
	_face_target(target, delta)
	if _player.has_method("choose_hand"):
		_player.call("choose_hand", (target.global_position - _player.global_position).normalized())
	_play_swing()
	Events.swing_started.emit()


func _on_stack_changed(count: int, capacity: int) -> void:
	_full = bool(Config.COMBAT["rest_when_full"]) and count >= capacity


func _resolve_hits() -> void:
	var damage: int = int(Config.LEVELS["damage"][0])
	var radius: float = float(Config.COMBAT["hit_radius"])
	var half_arc: float = deg_to_rad(float(Config.COMBAT["hit_arc_deg"]) * 0.5)
	var forward := Vector3(sin(_player.rotation.y), 0.0, cos(_player.rotation.y))
	var bears: Array = _field.bears
	var budget: int = _meat_budget()
	for bear: Node3D in bears:
		if not bear.alive or bear.state == bear.State.CLIMB:
			continue
		var offset := Vector3(bear.global_position.x - _player.global_position.x, 0.0, bear.global_position.z - _player.global_position.z)
		var dist: float = offset.length()
		var reach: float = radius + (float(Config.COMBAT["lock_slack"]) if bear == _target else 0.0)
		if dist > reach or dist < 0.001:
			continue
		var angle: float = forward.angle_to(offset / dist)
		if angle > half_arc:
			continue
		var meat_each: int = int(Config.BEARS["polar_meat"])
		if bear.hp <= damage and meat_each > budget:
			# Leave the bear standing when this kill would spill more than one steak.
			if bear.hp > 1:
				bear.take_hit(bear.hp - 1, _player.global_position)
				Events.bear_hit.emit(bear, bear.global_position)
			continue
		bear.take_hit(damage, _player.global_position)
		Events.bear_hit.emit(bear, bear.global_position)
		if bear.hp <= 0:
			budget -= meat_each
			_field.kill_bear(bear)


## Give a nearby pack a beat to close before the first poke.
func _pack_still_closing(target: Node3D) -> bool:
	var radius: float = float(Config.COMBAT["hit_radius"])
	var look: float = float(Config.BEARS["fight_range"])
	var others: int = 0
	var ready: int = 0
	var bears: Array = _field.bears
	for bear: Node3D in bears:
		if bear == target or not bear.alive or bear.state == bear.State.CLIMB:
			continue
		var dist: float = _player.global_position.distance_to(bear.global_position)
		if dist > look:
			continue
		others += 1
		if dist <= radius:
			ready += 1
	# A bear already inside the strike does not wait for one that is still outside it.
	if _player.global_position.distance_to(target.global_position) <= radius:
		return false
	return others > 0 and ready < 1


## Meat this swing may drop. One leftover steak is allowed, because a polar bear
## drops two and the starting pack holds five.
func _meat_budget() -> int:
	var carry: Node = _player.get_parent().get_node_or_null("Carry")
	var pool: Node = _player.get_parent().get_node_or_null("MeatPool")
	if carry == null or pool == null:
		return 99
	var room: int = GameState.capacity - int(carry.get("carried")) - int(pool.call("flying_count"))
	return maxi(room, 0) + 1


## Hold the spear while nearby meat can still fit, so the pack fills before the next kill.
func _meat_waiting() -> bool:
	if _player == null:
		return false
	var carry: Node = _player.get_parent().get_node_or_null("Carry")
	var pool: Node = _player.get_parent().get_node_or_null("MeatPool")
	if carry == null or pool == null:
		return false
	if int(carry.get("carried")) >= GameState.capacity:
		return false
	if int(pool.call("flying_count")) > 0:
		return true
	return bool(pool.call("settled_near", _player.global_position, float(Config.CARRY["collect_hold"])))


func _hunter_in_field() -> bool:
	var at: Vector3 = _player.global_position
	return at.z <= float(Config.MAP["field_a_max_z"]) + 0.25 \
		and at.z >= float(Config.MAP["field_a_min_z"]) - 0.25 \
		and absf(at.x) <= float(Config.MAP["field_a_max_x"]) + 0.5


func _nearest_in_start_range() -> Node3D:
	var best: Node3D = null
	var best_d: float = float(Config.COMBAT["start_range"])
	var bears: Array = _field.bears
	for bear: Node3D in bears:
		if not bear.alive or bear.state == bear.State.CLIMB:
			continue
		var dist: float = _player.global_position.distance_to(bear.global_position)
		if dist <= best_d:
			best_d = dist
			best = bear
	return best


func _face_target(target: Node3D, delta: float) -> void:
	var flat := Vector3(target.global_position.x - _player.global_position.x, 0.0, target.global_position.z - _player.global_position.z)
	if flat.length_squared() < 0.0001:
		return
	# Face the bear being struck. Aiming at the pack centre swung the blade past the nearest body.
	var desired: float = atan2(flat.x, flat.z)
	var speed: float = float(Config.COMBAT["face_speed"])
	_player.rotation.y = rotate_toward(_player.rotation.y, desired, speed * maxf(delta, 0.0))


func _play_swing() -> void:
	var moving: bool = Vector2(_player.velocity.x, _player.velocity.z).length() > 1.0
	if _player.get("steering") != null:
		moving = moving and bool(_player.get("steering"))
	var clip_name: String = "swing_run" if moving else "swing"
	if _anim == null or not _anim.has_animation(clip_name):
		return
	var clip: Animation = _anim.get_animation(clip_name)
	var interval: float = float(Config.COMBAT["swing_interval"])
	var speed: float = 1.0
	if clip != null and clip.length > 0.0 and interval > 0.0:
		speed = clip.length / interval
	_anim.speed_scale = 1.0
	_anim.stop()
	_anim.play(clip_name, 0.0, speed)
	_player.set("_playing", clip_name)


func _find_anim(node: Node) -> AnimationPlayer:
	if node == null:
		return null
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_anim(child)
		if found != null:
			return found
	return null
