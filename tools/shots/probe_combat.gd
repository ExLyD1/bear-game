extends SceneTree
## Fast combat stills for F3.5 pose checks. Not part of the evidence pack.

var waited: int = 0
var main: Node = null
var player: CharacterBody3D = null
var staged_bear: Node3D = null
var pending: int = 0
var stem: String = ""
var step: int = 0
var times: Array[float] = [0.16, 0.22, 0.28, 0.32, 0.36, 0.42]


func _init() -> void:
	call_deferred("_boot")


func _boot() -> void:
	await process_frame
	DisplayServer.window_set_size(Vector2i(1080, 1920))
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	main = packed.instantiate()
	root.add_child(main)
	player = main.get_node_or_null("Player") as CharacterBody3D
	DirAccess.make_dir_recursive_absolute("/tmp/probe_combat")


func _process(_delta: float) -> bool:
	if main == null or player == null:
		return false
	waited += 1
	if pending > 0:
		pending -= 1
		_hold()
		if pending == 0:
			_save(stem)
			step += 1
		return false
	if waited == 20:
		_stage()
		_snap()
	if waited >= 20:
		_hold()
	if waited >= 28 and pending == 0 and step < times.size():
		_pose(times[step])
		stem = "t_%.2f" % times[step]
		pending = 5
	if step == times.size() - 1 and pending == 0 and waited >= 28:
		_flash()
	if step >= times.size() and pending == 0:
		quit(0)
	return false


func _stage() -> void:
	var field: Node = main.get_node_or_null("BearField")
	if field == null or field.bears.is_empty():
		return
	var bear: Node3D = null
	for item: Node3D in field.bears:
		if item.alive:
			bear = item
			break
	if bear == null:
		return
	for i: int in field.bears.size():
		var other: Node3D = field.bears[i]
		if other == bear:
			continue
		other.visible = false
		other.global_position = Vector3(-20.0 - float(i), -4.0, -20.0)
	staged_bear = bear
	_hold()
	var combat: Node = player.get_node_or_null("Combat")
	if combat != null:
		combat.set_process(false)
		combat.set_physics_process(false)
	field.set_process(false)


func _hold() -> void:
	if staged_bear == null or player == null:
		return
	staged_bear.global_position = Vector3(-0.95, 0.0, -19.05)
	player.global_position = Vector3(0.52, 0.0, -16.88)
	player.rotation.y = atan2(-1.47, -2.17)
	player.velocity = Vector3.ZERO


func _pose(clip_time: float) -> void:
	player.set("swinging", true)
	var anim: AnimationPlayer = _anim(player.get_node_or_null("Hunter"))
	if anim == null:
		return
	anim.speed_scale = 1.0
	anim.play("swing")
	anim.seek(clip_time, true)
	anim.speed_scale = 0.0


func _flash() -> void:
	if staged_bear == null:
		return
	staged_bear.take_hit(1, player.global_position)
	var events: Node = root.get_node_or_null("Events")
	if events != null:
		events.bear_hit.emit(staged_bear, staged_bear.global_position)
	var field: Node = main.get_node_or_null("BearField")
	if field != null:
		field.set_process(true)
		if field.has_method("step"):
			field.call("step", 0.05)
		field.set_process(false)


func _snap() -> void:
	var camera: Camera3D = player.get_node_or_null("CameraRig") as Camera3D
	if camera != null and camera.has_method("snap_to_target"):
		camera.call("snap_to_target")


func _save(name: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png("/tmp/probe_combat/%s.png" % name)
	print("probe ", name)


func _anim(node: Node) -> AnimationPlayer:
	if node == null:
		return null
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _anim(child)
		if found != null:
			return found
	return null
