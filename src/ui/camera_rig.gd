extends Camera3D
## CameraRig — the fixed tilted follow camera (M0).
##
## Scene: attached to the Camera3D that lives inside scenes/player/player.tscn
## (built by the human in the editor). Presentation only: it reads a position and
## writes its own transform. No game logic, no GameState, no Events.
##
## The design is a *fixed* framing: always behind-above the player, always the same
## tilt, never rotated by the player or by input. The camera never yaws with the
## character — the world keeps a constant screen orientation, so "stick up" always
## means "away from the reader" no matter which way the capsule is facing.
##
## Every number comes from Config.CAMERA. There are no literals here beyond the
## neutral 0.0 used for yaw and roll.
##
## Camera shake belongs to M8 (src/ui/feedback.gd) and is deliberately absent.


## The node to follow. Leave this empty in the common case: the rig is a child of
## the player, so the parent is the target. Set it only if the camera is moved out
## of player.tscn and has to find the player somewhere else in the tree.
@export var target_path: NodePath

## Resolved once in _ready(). Never re-resolved per frame.
var _target: Node3D = null

## World-space offset from the target, precomputed from Config in _ready().
var _offset: Vector3 = Vector3.ZERO

## Fixed orientation, precomputed from Config in _ready(). Yaw and roll stay 0.
var _fixed_rotation: Vector3 = Vector3.ZERO

## Exponential-damping weight, in 1/s. Cached to keep the Dictionary lookup out of
## the per-frame path.
var _follow_weight: float = 0.0

## False until the first _process tick has placed the camera. The first frame snaps
## to the exact desired transform instead of sliding in from the scene origin.
var _placed: bool = false
var _nudge: float = 0.0

## 0 is a short stack, 1 is the tallest tower.
var stack_ratio: float = 0.0

## Giant's arena uses a wider framing than the stack zoom.
var in_arena: bool = false

var _base_offset: Vector3 = Vector3.ZERO
var _look_height: float = 0.0
var _look_lift: float = 0.0
var _look: float = 0.0
var _zoom: float = 1.0
var _stack_zoom: float = 0.15
var _arena_zoom: float = 1.3


func _ready() -> void:
	# THE important line. This Camera3D is a child of the player, and the player
	# rotates its own yaw toward the movement direction (see scenes/player/player.gd
	# _face_movement). Without top_level the camera would inherit that yaw and swing
	# around the character every time they turn — the classic third-person-camera
	# failure. top_level detaches this node from the parent transform entirely, so
	# the global_position / rotation written below are the final word.
	top_level = true

	# Portrait phones range from 16:9 to 20:9. Camera3D defaults to KEEP_HEIGHT, which
	# fixes the vertical FOV and lets the horizontal extent shrink as the screen gets
	# taller — so a framing tuned on one phone shows a different amount of world on
	# another. KEEP_WIDTH pins the horizontal extent instead: taller phones simply see
	# more vertically, which is what stretch/aspect="expand" already does for the UI.
	keep_aspect = Camera3D.KEEP_WIDTH
	fov = float(Config.CAMERA["fov"])

	_target = _resolve_target()
	Events.bear_hit.connect(_on_bear_hit)
	Events.stack_changed.connect(_on_stack_changed)
	if _target == null:
		push_error(
			"camera_rig.gd: no follow target. Set the 'target_path' export on '%s' "
			% [name]
			+ "to a Node3D, or make this camera a child of a Node3D (the player). "
			+ "Camera processing is now disabled."
		)
		set_process(false)
		return

	_cache_config()


## Uses target_path when it is set, otherwise falls back to the parent node, which
## is the normal case for a camera living inside player.tscn. Returns null when
## neither resolves to a Node3D.
func _resolve_target() -> Node3D:
	if not target_path.is_empty():
		return get_node_or_null(target_path) as Node3D
	return get_parent() as Node3D


## Reads Config.CAMERA once. distance_behind is applied on world +Z: a Godot camera
## looks down its own -Z, so sitting at +Z from the player with yaw 0 puts the
## player in front of the lens. height lifts it, pitch_deg tips it back down.
func _cache_config() -> void:
	var distance_behind: float = float(Config.CAMERA["distance_behind"])
	var height: float = float(Config.CAMERA["height"])
	var pitch_deg: float = float(Config.CAMERA["pitch_deg"])
	_follow_weight = float(Config.CAMERA["follow_lerp_weight"])
	_stack_zoom = float(Config.CAMERA["stack_zoom"])
	_arena_zoom = float(Config.CAMERA["arena_zoom"])

	_base_offset = Vector3(0.0, height, distance_behind)
	_look_height = float(Config.CAMERA["look_height"])
	_look_lift = float(Config.CAMERA["look_lift"])
	_look = _look_height
	_offset = _base_offset
	# Negative X rotation tilts the lens downward by pitch_deg. Yaw and roll are 0
	# and stay 0 forever — that is what makes the framing fixed.
	_fixed_rotation = Vector3(-deg_to_rad(pitch_deg), 0.0, 0.0)


## Visual smoothing runs at display rate, not on the physics tick the player moves
## on (60 Hz, see docs/02-architecture.md): the damping below is what decouples the
## camera from the tick rate, so it has to run on every drawn frame.
func _process(delta: float) -> void:
	var target_zoom: float = 1.0 + clampf(stack_ratio, 0.0, 1.0) * _stack_zoom
	var target_look: float = _look_height
	if in_arena:
		target_zoom = _arena_zoom
	else:
		# A tall tower needs the frame to rise, or the top and FULL leave the 16:9 picture.
		target_look += _look_lift * clampf(stack_ratio, 0.0, 1.0)
	var t: float = 1.0 - exp(-_follow_weight * delta)
	_zoom = lerpf(_zoom, target_zoom, t)
	_look = lerpf(_look, target_look, t)
	_offset = _base_offset * _zoom
	# The offset is world-space, added to the target's position only. The target's
	# basis is never consulted, so the player's yaw cannot reach the camera.
	var anchor: Vector3 = _target.global_position + Vector3(0.0, _look, 0.0)
	var desired: Vector3 = anchor + _offset

	if not _placed:
		_placed = true
		_zoom = target_zoom
		_look = target_look
		_offset = _base_offset * _zoom
		anchor = _target.global_position + Vector3(0.0, _look, 0.0)
		global_position = anchor + _offset
		global_rotation = _fixed_rotation
		return

	global_position = global_position.lerp(desired, t)
	if _nudge > 0.0:
		_nudge = maxf(_nudge - delta, 0.0)
		global_position.z += float(Config.CAMERA["hit_nudge"]) * (_nudge / 0.08)
	# Rewritten every frame rather than set once, so nothing else can drift it.
	# No look_at: the tilt is fixed by design, and look_at would jitter frame to
	# frame and degenerate when the camera is directly above the target.
	global_rotation = _fixed_rotation


func _on_bear_hit(_bear: Node3D, _pos: Vector3) -> void:
	_nudge = 0.08


## Zoom follows how tall the tower really is, so a small starter stack keeps the close view.
func _on_stack_changed(count: int, _capacity: int) -> void:
	var from: float = float(Config.CAMERA["zoom_from"])
	var full: float = float(Config.CAMERA["zoom_full"])
	stack_ratio = clampf((float(count) - from) / (full - from), 0.0, 1.0)
