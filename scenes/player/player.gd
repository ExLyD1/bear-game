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
const ACTION_LEFT: StringName = &"ui_left"
const ACTION_RIGHT: StringName = &"ui_right"
const ACTION_UP: StringName = &"ui_up"
const ACTION_DOWN: StringName = &"ui_down"

## Squared-length threshold below which the stick counts as centred. The joystick
## applies its own dead zone; this only guards against dividing by a zero vector.
const INPUT_EPSILON: float = 0.0001


func _physics_process(delta: float) -> void:
	var input: Vector2 = Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN)
	# Screen-up on the stick is -Z in the world, which is where the fixed camera looks.
	var direction: Vector3 = Vector3(input.x, 0.0, input.y)

	_apply_ground_movement(direction, delta)
	_face_movement(direction, delta)
	_apply_gravity(delta)

	move_and_slide()


## Accelerates toward the stick direction and decelerates to a stop when it is
## centred, both at the rates in Config.PLAYER. Only the horizontal plane; the
## vertical component belongs to gravity.
func _apply_ground_movement(direction: Vector3, delta: float) -> void:
	var speed: float = float(GameState.walk_speed)
	var target: Vector3 = direction * speed
	var rate: float = float(Config.PLAYER["acceleration"])
	if direction.length_squared() < INPUT_EPSILON:
		rate = float(Config.PLAYER["deceleration"])

	var planar: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	planar = planar.move_toward(target, rate * delta)
	velocity.x = planar.x
	velocity.z = planar.z


## Turns the body to face where it is going, at Config.PLAYER.turn_speed.
## Holds the last heading while the stick is centred instead of snapping to zero.
func _face_movement(direction: Vector3, delta: float) -> void:
	if direction.length_squared() < INPUT_EPSILON:
		return
	var desired_yaw: float = atan2(direction.x, direction.z)
	var turn_speed: float = float(Config.PLAYER["turn_speed"])
	rotation.y = rotate_toward(rotation.y, desired_yaw, turn_speed * delta)


## Keeps the capsule on the floor. The value is the project's own gravity setting,
## so it is not a magic number and does not belong in Config.
func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
		return
	velocity += get_gravity() * delta
