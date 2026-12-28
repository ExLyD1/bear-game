extends Node3D
## Field A pool. Bears are created once at load and reused. SPEC 6.4 and 9.2.

var bears: Array[Node3D] = []


func _ready() -> void:
	var packed: PackedScene = load("res://assets/models/bear.glb") as PackedScene
	if packed == null:
		push_error("bear_field.gd: bear.glb is missing")
		return
	var player: Node3D = get_parent().get_node_or_null("Player") as Node3D
	var count: int = int(Config.BEARS["field_a_count"])
	var min_corner := Vector3(
		float(Config.MAP["field_a_min_x"]), 0.0, float(Config.MAP["field_a_min_z"])
	)
	var max_corner := Vector3(
		float(Config.MAP["field_a_max_x"]), 0.0, float(Config.MAP["field_a_max_z"])
	)
	for i: int in count:
		var bear: Node3D = packed.instantiate() as Node3D
		bear.name = "Bear_%d" % i
		bear.set_script(load("res://src/systems/bear.gd"))
		add_child(bear)
		var x: float = lerpf(min_corner.x + 1.0, max_corner.x - 1.0, float(i) / float(maxi(count - 1, 1)))
		var z: float = -10.0 - float(i % 3) * 1.6
		bear.global_position = Vector3(x, 0.0, z)
		bear.setup(1000 + i * 17, min_corner, max_corner, player)
		bears.append(bear)


func living_count() -> int:
	var n: int = 0
	for bear: Node3D in bears:
		if bear.alive:
			n += 1
	return n
