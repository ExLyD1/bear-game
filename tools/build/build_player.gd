extends SceneTree
## Builds scenes/player/player.tscn. Run:
##   godot --headless --path . -s tools/build/build_player.gd


func _init() -> void:
	# Autoloads are not ready during SceneTree._init (SPEC.md 4.1).
	await process_frame
	var lib: GDScript = load("res://tools/build/builder_lib.gd") as GDScript
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(load("res://scenes/player/player.gd"))

	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8

	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	collision.shape = shape
	# Origin sits on the feet. The capsule is centred, so lift it by half its height.
	collision.position = Vector3(0, 0.9, 0)
	player.add_child(collision)

	var hunter_scene: PackedScene = load("res://assets/models/hunter.glb") as PackedScene
	if hunter_scene == null:
		push_error("build_player.gd: hunter.glb is missing. Run tools/blender/build_models.sh.")
		quit(1)
		return
	var hunter: Node = hunter_scene.instantiate()
	hunter.name = "Hunter"
	# Larger than life so the blue coat wins the portrait frame (SPEC 12.1).
	# Runtime also applies Config.PLAYER.visual_scale.
	if hunter is Node3D:
		var visual: float = float(Config.PLAYER["visual_scale"])
		(hunter as Node3D).scale = Vector3(visual, visual, visual)
	player.add_child(hunter)

	var combat := Node.new()
	combat.name = "Combat"
	combat.set_script(load("res://src/systems/player_combat.gd"))
	player.add_child(combat)

	var camera := Camera3D.new()
	camera.name = "CameraRig"
	camera.current = true
	camera.set_script(load("res://src/ui/camera_rig.gd"))
	player.add_child(camera)

	lib.ensure_dir("res://scenes/player/player.tscn")
	lib.save_scene(player, "res://scenes/player/player.tscn")
	player.free()
	quit()
