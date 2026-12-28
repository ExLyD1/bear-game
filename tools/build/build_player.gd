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
	player.add_child(collision)

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.36078432, 0.41960785, 0.47843137, 1)
	material.roughness = 0.9

	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	mesh.material = material

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "MeshInstance3D"
	mesh_instance.mesh = mesh
	player.add_child(mesh_instance)

	var camera := Camera3D.new()
	camera.name = "CameraRig"
	camera.current = true
	camera.set_script(load("res://src/ui/camera_rig.gd"))
	player.add_child(camera)

	lib.ensure_dir("res://scenes/player/player.tscn")
	lib.save_scene(player, "res://scenes/player/player.tscn")
	player.free()
	quit()
