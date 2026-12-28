extends SceneTree
## Windowed screenshot tool. Headless cannot draw (SPEC.md 16.3).
##   xvfb-run ... godot --path . -s tools/shots/take_shots.gd -- width=1080 height=1920

var width: int = 1080
var height: int = 1920
var out_dir: String = "res://reports/shots"
var waited: int = 0
var main: Node = null
var player: CharacterBody3D = null
var sheet_frames: Array[Image] = []
var swing_frames: Array[Image] = []
var failed: bool = false


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"width":
				width = int(parts[1])
			"height":
				height = int(parts[1])
			"out":
				out_dir = parts[1]
	call_deferred("_boot")


func _boot() -> void:
	await process_frame
	DisplayServer.window_set_size(Vector2i(width, height))
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("take_shots.gd: main.tscn missing")
		quit(2)
		return
	main = packed.instantiate()
	root.add_child(main)
	player = main.get_node_or_null("Player") as CharacterBody3D
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))


func _process(_delta: float) -> bool:
	if main == null:
		return false
	waited += 1
	if waited == 12:
		_save_shot("first_second_%dx%d" % [width, height])
	if waited == 16:
		Input.action_press("move_up", 1.0)
	if waited >= 20 and waited < 32:
		var img: Image = _grab()
		if img != null:
			img.resize(270, int(270.0 * float(height) / float(width)), Image.INTERPOLATE_BILINEAR)
			sheet_frames.append(img)
	if waited == 32:
		Input.action_release("move_up")
		_save_contact_sheet("hunter_walk_%dx%d" % [width, height])
		_save_shot("north_forest_%dx%d" % [width, height])
	if waited == 48:
		_save_shot("bear_field_%dx%d" % [width, height])
		_stage_swing()
	if waited > 48 and waited < 130:
		_hold_swing_stage()
	if waited >= 52 and waited < 64:
		var swing_img: Image = _grab()
		if swing_img != null:
			swing_img.resize(270, int(270.0 * float(height) / float(width)), Image.INTERPOLATE_BILINEAR)
			swing_frames.append(swing_img)
	if waited == 60:
		_save_shot("mid_swing_%dx%d" % [width, height])
	if waited == 64:
		_save_contact_sheet_from(swing_frames, "hunter_swing_%dx%d" % [width, height])
	if waited == 66:
		_save_shot("bear_hit_%dx%d" % [width, height])
	if waited == 78:
		_kill_staged_bear()
		swing_frames.clear()
	if waited >= 80 and waited < 92:
		var death_img: Image = _grab()
		if death_img != null:
			death_img.resize(270, int(270.0 * float(height) / float(width)), Image.INTERPOLATE_BILINEAR)
			swing_frames.append(death_img)
	if waited == 84:
		_save_shot("bear_death_%dx%d" % [width, height])
	if waited == 92:
		_save_contact_sheet_from(swing_frames, "bear_death_%dx%d" % [width, height])
		swing_frames.clear()
	if waited == 130:
		_save_shot("meat_drop_%dx%d" % [width, height])
		_clear_bears_for_carry()
		_stand_on_meat()
	if waited > 130 and waited < 190:
		_stand_on_meat()
	if waited == 190:
		_save_shot("meat_pickup_%dx%d" % [width, height])
		_fill_the_stack()
	if waited > 190 and waited < 280:
		_stand_on_meat()
	if waited == 280:
		_save_shot("full_tag_%dx%d" % [width, height])
		_hide_loose_meat()
	if waited == 282:
		_hide_loose_meat()
		_save_shot("stack_5_%dx%d" % [width, height])
		_set_capacity(18)
		_fill_the_stack()
	if waited > 280 and waited < 400:
		_stand_on_meat()
	if waited == 400:
		_save_shot("stack_18_%dx%d" % [width, height])
		_set_capacity(50)
		_fill_the_stack()
	if waited > 400 and waited < 520:
		_stand_on_meat()
	if waited == 520:
		sheet_frames.clear()
		Input.action_press("move_down", 1.0)
	if waited >= 522 and waited < 534:
		var sway_img: Image = _grab()
		if sway_img != null:
			sway_img.resize(270, int(270.0 * float(height) / float(width)), Image.INTERPOLATE_BILINEAR)
			sheet_frames.append(sway_img)
	if waited == 534:
		Input.action_release("move_down")
		_save_contact_sheet("stack_sway_%dx%d" % [width, height])
	if waited == 560:
		_save_shot("stack_50_%dx%d" % [width, height])
		_stage_deposit()
	if waited == 563:
		_save_shot("deposit_%dx%d" % [width, height])
		quit(1 if failed else 0)
	return false


func _save_shot(stem: String) -> void:
	var img: Image = _grab()
	if img == null:
		failed = true
		return
	var path: String = "%s/%s.png" % [out_dir, stem]
	var err: int = img.save_png(path)
	if err != OK:
		push_error("take_shots.gd: could not write %s" % path)
		failed = true
		return
	print("shot ", path)


func _stage_swing() -> void:
	if player == null or main == null:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field == null or field.bears.is_empty():
		return
	var bear: Node3D = _living_bear(field)
	if bear == null:
		return
	for i: int in field.bears.size():
		var other: Node3D = field.bears[i]
		if other == bear or not other.alive:
			continue
		other.global_position = Vector3(-6.5 + float(i) * 0.4, 0.0, -16.2)
	bear.global_position = Vector3(0.0, 0.0, -12.0)
	player.global_position = Vector3(0.0, 0.0, -10.3)
	player.rotation.y = PI
	# Leave the field running so flash, squash and the death sink still step.
	# _hold_swing_stage keeps the staged bear in place.


func _kill_staged_bear() -> void:
	if main == null:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field == null:
		return
	var bear: Node3D = _living_bear(field)
	if bear != null:
		field.kill_bear(bear)


func _clear_bears_for_carry() -> void:
	if player == null or main == null:
		return
	var combat: Node = player.get_node_or_null("Combat")
	if combat != null:
		combat.set_process(false)
		combat.set_physics_process(false)
	var field: Node = main.get_node_or_null("BearField")
	if field == null:
		return
	field.set_process(false)
	for i: int in field.bears.size():
		var bear: Node3D = field.bears[i]
		bear.visible = false
		bear.global_position = Vector3(-18.0 - float(i), -4.0, -18.0)


func _stand_on_meat() -> void:
	if player == null or main == null:
		return
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool == null:
		return
	for piece: Node3D in pool.pieces:
		if piece.visible:
			player.global_position = Vector3(piece.global_position.x, player.global_position.y, piece.global_position.z)
			return


func _hide_loose_meat() -> void:
	if main == null:
		return
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool == null:
		return
	for piece: Node3D in pool.pieces:
		piece.visible = false


func _stage_deposit() -> void:
	if player == null or main == null:
		return
	var state: Node = root.get_node_or_null("GameState")
	if state != null:
		state.call("set_capacity", 5)
	var carry: Node = main.get_node_or_null("Carry")
	var events: Node = root.get_node_or_null("Events")
	if events != null:
		for _i: int in 4:
			events.call("emit_signal", "bear_died", player.global_position)
	player.global_position = Vector3(0.0, 0.0, 0.0)
	if carry != null:
		carry.set("carried", 5)
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool != null:
		for piece: Node3D in pool.pieces:
			piece.visible = false


func _set_capacity(value: int) -> void:
	var state: Node = root.get_node_or_null("GameState")
	if state != null:
		state.call("set_capacity", value)


func _fill_the_stack() -> void:
	if player == null:
		return
	var events: Node = root.get_node_or_null("Events")
	if events == null:
		return
	var state: Node = root.get_node_or_null("GameState")
	var want: int = 5
	if state != null:
		want = int(state.get("capacity"))
	var drops: int = int(ceil(float(want) / 2.0)) + 2
	for _i: int in drops:
		events.call("emit_signal", "bear_died", player.global_position)


func _living_bear(field: Node) -> Node3D:
	for bear: Node3D in field.bears:
		if bear.alive and bear.state != bear.State.CLIMB:
			return bear
	return null


func _hold_swing_stage() -> void:
	if player == null or main == null:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field == null or field.bears.is_empty():
		return
	var bear: Node3D = _living_bear(field)
	if bear == null:
		return
	bear.global_position = Vector3(0.0, 0.0, -12.0)
	player.global_position = Vector3(0.0, 0.0, -10.3)
	player.rotation.y = PI
	player.velocity = Vector3.ZERO
	player.velocity = Vector3.ZERO


func _save_contact_sheet(stem: String) -> void:
	_save_contact_sheet_from(sheet_frames, stem)


func _save_contact_sheet_from(frames: Array[Image], stem: String) -> void:
	if frames.size() < 12:
		push_error("take_shots.gd: contact sheet needs 12 frames, got %d" % frames.size())
		failed = true
		return
	var tw: int = frames[0].get_width()
	var th: int = frames[0].get_height()
	var sheet := Image.create(tw * 4, th * 3, false, frames[0].get_format())
	sheet.fill(Color(0.1, 0.1, 0.12))
	for i: int in frames.size():
		var x: int = (i % 4) * tw
		var y: int = int(i / 4) * th
		sheet.blit_rect(frames[i], Rect2i(0, 0, tw, th), Vector2i(x, y))
	var path: String = "%s/%s_sheet.png" % [out_dir, stem]
	sheet.save_png(path)
	print("sheet ", path)


func _grab() -> Image:
	var tex: ViewportTexture = root.get_viewport().get_texture()
	if tex == null:
		push_error("take_shots.gd: viewport texture missing (headless?)")
		return null
	var img: Image = tex.get_image()
	if img == null:
		push_error("take_shots.gd: could not read viewport image")
		return null
	return img
