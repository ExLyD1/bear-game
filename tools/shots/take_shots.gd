extends SceneTree
## Windowed screenshot tool. Headless cannot draw (SPEC.md 16.3).
##   xvfb-run ... godot --path . -s tools/shots/take_shots.gd -- width=1080 height=1920

var width: int = 1080
var height: int = 1920
var out_dir: String = "res://reports/shots"
var frames_to_wait: int = 12
var waited: int = 0
var main: Node = null
var shots: Array[Dictionary] = [
	{"name": "first_second", "wait": 8},
]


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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))


func _process(_delta: float) -> bool:
	if main == null:
		return false
	waited += 1
	if waited == 10:
		_save_shot("first_second_%dx%d" % [width, height])
	if waited == 22:
		_save_contact_sheet("capsule_walk_%dx%d" % [width, height])
		quit(0)
	return false


func _save_shot(stem: String) -> void:
	var img: Image = _grab()
	if img == null:
		return
	var path: String = "%s/%s.png" % [out_dir, stem]
	img.save_png(path)
	print("shot ", path)


func _save_contact_sheet(stem: String) -> void:
	# 12 frames over ~1 s, laid out 4 x 3.
	var tiles: Array[Image] = []
	for _i: int in 12:
		var img: Image = _grab()
		if img != null:
			img.resize(270, int(270.0 * float(height) / float(width)), Image.INTERPOLATE_BILINEAR)
			tiles.append(img)
		# Busy-wait a few frames between samples by spinning; contact sheet is best-effort.
		OS.delay_msec(80)
	if tiles.is_empty():
		return
	var tw: int = tiles[0].get_width()
	var th: int = tiles[0].get_height()
	var sheet := Image.create(tw * 4, th * 3, false, tiles[0].get_format())
	sheet.fill(Color(0.1, 0.1, 0.12))
	for i: int in tiles.size():
		var x: int = (i % 4) * tw
		var y: int = int(i / 4) * th
		sheet.blit_rect(tiles[i], Rect2i(0, 0, tw, th), Vector2i(x, y))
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
