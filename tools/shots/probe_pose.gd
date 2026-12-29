extends SceneTree
## Fast hunter/bear clip sheet. Not part of the evidence pack.

var hunter: Node3D = null
var bear: Node3D = null
var anim: AnimationPlayer = null
var camera: Camera3D = null
var waited: int = 0
var times: Array[float] = [0.00, 0.12, 0.18, 0.22, 0.26, 0.30, 0.34, 0.40, 0.46]
var step: int = 0
var pending: int = 0


func _init() -> void:
	call_deferred("_boot")


func _boot() -> void:
	await process_frame
	DisplayServer.window_set_size(Vector2i(1080, 1920))
	var world := Node3D.new()
	root.add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	light.light_energy = 0.70
	world.add_child(light)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#b9cfe0")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a9c8f0")
	environment.ambient_light_energy = 0.40
	env.environment = environment
	world.add_child(env)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20.0, 20.0)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#b9cfe0")
	ground.material_override = mat
	world.add_child(ground)
	var hunter_scene: PackedScene = load("res://assets/models/hunter.glb") as PackedScene
	hunter = hunter_scene.instantiate() as Node3D
	hunter.scale = Vector3(1.68, 1.68, 1.68)
	hunter.position = Vector3(0.45, 0.0, -17.00)
	hunter.rotation.y = atan2(-1.40, -2.05)
	world.add_child(hunter)
	var bear_scene: PackedScene = load("res://assets/models/bear.glb") as PackedScene
	bear = bear_scene.instantiate() as Node3D
	bear.position = Vector3(-0.95, 0.0, -19.05)
	world.add_child(bear)
	anim = _find_anim(hunter)
	camera = Camera3D.new()
	camera.fov = 55.0
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	world.add_child(camera)
	camera.current = true
	_place_camera()
	DirAccess.make_dir_recursive_absolute("/tmp/probe_pose")
	if anim != null:
		var clip: Animation = anim.get_animation("swing")
		if clip != null:
			print("swing length ", clip.length)


func _process(_delta: float) -> bool:
	if hunter == null:
		return false
	waited += 1
	if pending > 0:
		pending -= 1
		if pending == 0:
			_save("c_%.2f" % times[step])
			step += 1
		return false
	if waited < 8:
		return false
	if step >= times.size():
		quit(0)
		return false
	_pose(times[step])
	pending = 3
	return false


func _pose(clip_time: float) -> void:
	if anim == null:
		return
	anim.play("swing")
	anim.seek(clip_time, true)
	anim.speed_scale = 0.0
	_place_camera()


func _place_camera() -> void:
	var target: Vector3 = hunter.global_position + Vector3(0.0, 1.1, 0.0)
	camera.global_position = hunter.global_position + Vector3(0.0, 8.5, 7.0)
	camera.look_at(target, Vector3.UP)


func _save(name: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	var crop: Image = img.get_region(Rect2i(280, 620, 560, 520))
	crop.save_png("/tmp/probe_pose/%s.png" % name)
	img.save_png("/tmp/probe_pose/full_%s.png" % name)
	print("pose ", name)


func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_anim(child)
		if found != null:
			return found
	return null
