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


func _save_contact_sheet(stem: String) -> void:
	if sheet_frames.size() < 12:
		push_error("take_shots.gd: contact sheet needs 12 frames, got %d" % sheet_frames.size())
		failed = true
		return
	var tw: int = sheet_frames[0].get_width()
	var th: int = sheet_frames[0].get_height()
	var sheet := Image.create(tw * 4, th * 3, false, sheet_frames[0].get_format())
	sheet.fill(Color(0.1, 0.1, 0.12))
	for i: int in sheet_frames.size():
		var x: int = (i % 4) * tw
		var y: int = int(i / 4) * th
		sheet.blit_rect(sheet_frames[i], Rect2i(0, 0, tw, th), Vector2i(x, y))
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
