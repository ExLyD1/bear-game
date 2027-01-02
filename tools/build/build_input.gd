extends SceneTree
## Writes move_* actions into project.godot. Dead zone 0. SPEC.md 9.2.


func _init() -> void:
	await process_frame
	_bind("move_left", [KEY_LEFT, KEY_A])
	_bind("move_right", [KEY_RIGHT, KEY_D])
	_bind("move_up", [KEY_UP, KEY_W])
	_bind("move_down", [KEY_DOWN, KEY_S])
	var err: int = ProjectSettings.save()
	if err != OK:
		push_error("build_input.gd: ProjectSettings.save failed %s" % err)
		quit(1)
		return
	print("wrote move_* actions")
	quit()


func _bind(action: String, keys: Array) -> void:
	var events: Array = []
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		events.append(ev)
	ProjectSettings.set_setting("input/" + action, {"deadzone": 0.0, "events": events})
