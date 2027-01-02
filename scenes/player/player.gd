extends CharacterBody3D
## Player — the only thing the human controls. Movement is the entire verb set.
##
## Scene: scenes/player/player.tscn (built by the human in the editor).
## Attach this script to the CharacterBody3D root.
##
## Input comes from the InputMap, not from a node reference: Godot 4.7's
## VirtualJoystick pushes its stick vector into the same actions the arrow keys
## use, so this script is identical on a phone and in the editor and never has to
## reach across the tree to find the joystick.
##
## Every number lives in Config.PLAYER. Top speed is read from GameState because
## walk_speed is a save-model field that buy pads raise from M5 onwards; its
## default value is Config.PLAYER.walk_speed, so at M0 the two are the same.

## InputMap actions the movement reads. These are Godot's built-in UI actions, so
## they exist in a fresh project with no InputMap work, and the arrow keys drive
## the capsule in the editor. The VirtualJoystick node is pointed at the same four.
const ACTION_LEFT: StringName = &"move_left"
const ACTION_RIGHT: StringName = &"move_right"
const ACTION_UP: StringName = &"move_up"
const ACTION_DOWN: StringName = &"move_down"

## Squared-length threshold below which the stick counts as centred. The joystick
## applies its own dead zone; this only guards against dividing by a zero vector.
const INPUT_EPSILON: float = 0.0001

## Dead zone passed to Input.get_vector. It MUST be an explicit 0.0: the default (-1.0)
## averages the dead zones of the four actions, and Godot's built-in ui_* actions each
## carry 0.5 — which would ignore the first half of the virtual stick's throw and
## squeeze the analog range into the remaining half. Keyboard input is digital, so the
## bug is invisible in the editor and only appears on the phone. The VirtualJoystick
## node applies its own dead zone; that is the one that should be authoritative.
const INPUT_DEADZONE: float = 0.0

## Movement rates, cached from Config in _ready() so the per-tick path holds no
## Dictionary lookups. walk_speed is deliberately NOT cached: buy pads raise it from
## M5 onwards, so it is read live from GameState every tick.
var _acceleration: float = 0.0
var _deceleration: float = 0.0
var _turn_speed: float = 0.0
var _anim: AnimationPlayer = null
var _playing: String = ""
var swinging: bool = false
var carrying: bool = false
var steering: bool = false
## 1 holds the spear on local +X, -1 mirrors the model.
var hand: float = 1.0
var _skeleton: Skeleton3D = null
var _spine: int = -1
var _shelf_local: Vector3 = Vector3.ZERO
var _blend: float = 0.0


func _ready() -> void:
	_acceleration = float(Config.PLAYER["acceleration"])
	_deceleration = float(Config.PLAYER["deceleration"])
	_turn_speed = float(Config.PLAYER["turn_speed"])
	var hunter: Node3D = get_node_or_null("Hunter") as Node3D
	if hunter != null:
		var visual: float = float(Config.PLAYER["visual_scale"])
		hunter.scale = Vector3(visual, visual, visual)
	_blend = float(Config.PLAYER["clip_blend"])
	_anim = _find_player(hunter)
	if _anim != null:
		for clip_name: String in ["idle", "run", "carry_idle", "carry_run"]:
			if _anim.has_animation(clip_name):
				_anim.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
		_find_shelf(hunter)
	_play_clip("idle")
	Events.stack_changed.connect(_on_stack_changed)


func _find_player(node: Node) -> AnimationPlayer:
	if node == null:
		return null
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_player(child)
		if found != null:
			return found
	return null


func _find_shelf(hunter: Node3D) -> void:
	var found: Array[Node] = hunter.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_skeleton = found[0] as Skeleton3D
	_spine = _skeleton.find_bone("spine")
	if _spine < 0:
		return
	var visual: float = float(Config.PLAYER["visual_scale"])
	var shelf := Vector3(0.0, float(Config.CARRY["stack_base"]), -float(Config.CARRY["stack_back"])) / visual
	_shelf_local = _skeleton.get_bone_global_rest(_spine).affine_inverse() * shelf


## Where the first steak rests. It follows the spine so the tower stays on the pack.
func shelf_position() -> Vector3:
	if _spine < 0:
		return global_transform * Vector3(0.0, float(Config.CARRY["stack_base"]), -float(Config.CARRY["stack_back"]))
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_spine) * _shelf_local)


## Keep the spear on the side away from the camera, where the sweep reads best.
func choose_hand(aim: Vector3) -> void:
	var hunter: Node3D = get_node_or_null("Hunter") as Node3D
	if hunter == null:
		return
	# Put the spear on the bear's side. A small sideways aim still counts,
	# otherwise a north-facing swing sweeps away from a bear that stands a little left.
	if absf(aim.x) < 0.12:
		hand = 1.0
	else:
		hand = 1.0 if aim.x > 0.0 else -1.0
	hunter.scale.x = absf(hunter.scale.x) * hand


func _play_clip(clip_name: String) -> void:
	if _anim == null or (_playing == clip_name and _anim.is_playing()):
		return
	if _anim.has_animation(clip_name):
		_anim.play(clip_name, _blend)
		_playing = clip_name


func _physics_process(delta: float) -> void:
	var input: Vector2 = Input.get_vector(
		ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN, INPUT_DEADZONE
	)
	# Screen-up on the stick is -Z in the world, which is where the fixed camera looks.
	var direction: Vector3 = Vector3(input.x, 0.0, input.y)

	steering = direction.length_squared() >= INPUT_EPSILON
	_apply_ground_movement(direction, delta)
	_face_movement(direction, delta)
	_apply_gravity(delta)
	_update_locomotion_clip()

	move_and_slide()
	_keep_off_bears()
	_stay_in_play()


func _update_locomotion_clip() -> void:
	if swinging:
		return
	var planar: float = Vector2(velocity.x, velocity.z).length()
	if _anim != null:
		var rate: float = 1.0
		if planar > 0.35:
			rate = clampf(planar / float(Config.PLAYER["run_clip_speed"]), 0.6, 1.5)
		_anim.speed_scale = rate
	if carrying:
		if planar > 0.35:
			_play_clip("carry_run")
		else:
			_play_clip("carry_idle")
		return
	if planar > 0.35:
		_play_clip("run")
	else:
		_play_clip("idle")


## The hunt stays on the snow in front of the pines. SPEC 7 keeps the north edge closed.
func _stay_in_play() -> void:
	var north: float = float(Config.MAP["field_a_min_z"])
	if global_position.z < north:
		global_position.z = north


## Bears are not physics bodies, so the hunter would otherwise walk into them.
func _keep_off_bears() -> void:
	var field: Node = get_parent().get_node_or_null("BearField") if get_parent() != null else null
	if field == null:
		return
	var gap: float = float(Config.BEARS["player_gap"])
	for bear: Node3D in field.bears:
		if not bool(bear.get("alive")):
			continue
		var away := Vector3(global_position.x - bear.global_position.x, 0.0, global_position.z - bear.global_position.z)
		var dist: float = away.length()
		if dist < 0.001 or dist >= gap:
			continue
		global_position += away / dist * (gap - dist)


func _on_stack_changed(count: int, _capacity: int) -> void:
	carrying = count > 0


## Accelerates toward the stick direction and decelerates to a stop when it is
## centred, both at the rates in Config.PLAYER. Only the horizontal plane; the
## vertical component belongs to gravity.
func _apply_ground_movement(direction: Vector3, delta: float) -> void:
	var speed: float = float(GameState.walk_speed)
	var target: Vector3 = direction * speed
	var rate: float = _acceleration
	if direction.length_squared() < INPUT_EPSILON:
		rate = _deceleration

	var planar: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	planar = planar.move_toward(target, rate * delta)
	velocity.x = planar.x
	velocity.z = planar.z


## Turns the body to face where it is going, at Config.PLAYER.turn_speed.
## Holds the last heading while the stick is centred instead of snapping to zero.
func _face_movement(direction: Vector3, delta: float) -> void:
	if swinging:
		return
	if direction.length_squared() < INPUT_EPSILON:
		_face_fire(delta)
		return
	var desired_yaw: float = atan2(direction.x, direction.z)
	rotation.y = rotate_toward(rotation.y, desired_yaw, _turn_speed * delta)


## While standing in the drop zone, turn toward the fire so the pour is seen from the side.
func _face_fire(delta: float) -> void:
	var zone: Vector3 = Config.MAP["drop_zone"]
	var dx: float = global_position.x - zone.x
	var dz: float = global_position.z - zone.z
	var radius: float = float(Config.MAP["drop_radius"])
	if dx * dx + dz * dz > radius * radius:
		return
	var fire: Vector3 = Config.MAP["fire_1"]
	var desired_yaw: float = atan2(fire.x - global_position.x, fire.z - global_position.z)
	rotation.y = rotate_toward(rotation.y, desired_yaw, _turn_speed * delta)


## Keeps the capsule on the floor. The value is the project's own gravity setting,
## so it is not a magic number and does not belong in Config.
func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
		return
	velocity += get_gravity() * delta
