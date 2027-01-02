extends "res://tools/bot/run_bot.gd"
## Windowed screenshot tool. Headless cannot draw (SPEC.md 16.3).
##   xvfb-run ... godot --path . --fixed-fps 60 -s tools/shots/take_shots.gd -- width=1080 height=1920
## The hunt is photographed from live play driven by the bot. Only the later
## upgrade-sized stacks are staged. Frames nobody needs are simulated without drawing.

var width: int = 1080
var height: int = 1920
var out_dir: String = "res://reports/shots"
var only: String = ""

var main: Node = null
var combat: Node = null
var carry: Node = null
var pool: Node = null
var field: Node = null
var failed: bool = false
var driving: bool = false
var hits: int = 0
var kills: int = 0
var swings: int = 0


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
			"only":
				only = parts[1]
	rng.seed = 1
	call_deferred("_run")


func _process(delta: float) -> bool:
	if driving:
		elapsed += delta
		_play_core()
	return false


func _run() -> void:
	await process_frame
	DisplayServer.window_set_size(Vector2i(width, height))
	RenderingServer.render_loop_enabled = false
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	player = main.get_node("Player") as CharacterBody3D
	combat = player.get_node("Combat")
	carry = main.get_node("Carry")
	pool = main.get_node("MeatPool")
	field = main.get_node("BearField")
	var events: Node = root.get_node("Events")
	events.connect("bear_hit", func(_b: Node3D, _p: Vector3) -> void: hits += 1)
	events.connect("bear_died", func(_p: Vector3) -> void: kills += 1)
	events.connect("bear_died", _on_bear_died)
	events.connect("swing_started", func() -> void: swings += 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	if only == "" or only == "live":
		await _live()
	if only == "" or only == "staged":
		await _staged()
	quit(1 if failed else 0)


func _live() -> void:
	await _frames(150)
	await _shot("first_second")
	driving = true
	await _frames(75)
	await _sheet("hunter_walk")
	await _contact_before_hit()
	await _shot("mid_swing")
	await _until(func() -> bool: return hits >= 1 and _bear_flashing())
	await _frames(2)
	await _shot("bear_hit")
	await _until(func() -> bool: return kills >= 1)
	await _until(func() -> bool: return bool(pool.call("burst_airborne")) and not _bear_flashing())
	# Catch the fountain while steaks are still high and already off every bear.
	await _until(func() -> bool: return _burst_in_air_clear())
	await _shot("meat_drop")
	await _until(func() -> bool: return _bear_half_sunk())
	await _shot("bear_death")
	await _until(func() -> bool: return int(carry.get("carried")) >= 1)
	await _until(func() -> bool: return bool(pool.call("readable_flight")))
	await _shot("meat_pickup")
	var seen: int = swings
	await _until(func() -> bool: return swings > seen)
	await _until(func() -> bool: return bool(combat.get("swinging")))
	await _frames(8)
	await _sheet("hunter_swing")
	await _until(func() -> bool: return int(carry.get("carried")) >= 5)
	# Catch the tower while the hunter still faces the field. Walking home turns the
	# back stack into a column behind the hood.
	await _frames(8)
	await _shot("full_tag")
	await _frames(10)
	await _shot("stack_5")
	await _until(func() -> bool: return _in_drop_zone() and int(carry.get("carried")) < 5)
	# A steak leaving the tower is still high. Waiting for a low steak missed the arc.
	await _until(func() -> bool: return int(carry.get("carried")) > 0 and _pour_in_flight())
	await _shot("deposit_5")


func _staged() -> void:
	driving = false
	_release_move()
	var events: Node = root.get_node("Events")
	var state: Node = root.get_node("GameState")
	pool.call("clear_loose")
	while bool(carry.call("take_one")):
		pass
	var south: float = float(Config.MAP["field_a_max_z"])
	await _place(Vector3(0.0, 0.0, south + 6.5), PI)
	await _frames(200)
	await _shot("bear_field")
	await _place(Vector3(6.0, 0.0, float(Config.MAP["field_a_min_z"]) - 1.0), PI)
	combat.set_physics_process(false)
	Input.action_press("move_up", 1.0)
	await _frames(20)
	_release_move()
	await _frames(20)
	await _shot("north_forest")

	# Death sheet from the first frame of the kill, on a bear the hunter walked up to.
	await _place(Vector3(0.0, 0.0, south + 3.0), PI)
	combat.set_physics_process(true)
	driving = true
	var before: int = kills
	await _until(func() -> bool: return kills > before)
	await _sheet("bear_death")
	driving = false
	_release_move()
	combat.set_physics_process(false)
	await _frames(40)
	combat.set("swinging", false)
	player.set("swinging", false)
	pool.call("clear_loose")

	for size: int in [18, 50]:
		state.call("set_capacity", size)
		# south + 8 used to sit in camp. With Field A ending at z -8 it lands on the drop zone and pours the stack.
		await _place(Vector3(-3.0, 0.0, south + 4.2), PI * 0.5)
		for _i: int in int(ceili(float(size) / 2.0)):
			events.call("emit_signal", "bear_died", player.global_position)
		await _frames(40)
		driving = true
		await _until(func() -> bool: return int(carry.get("carried")) >= size)
		driving = false
		_release_move()
		pool.call("clear_loose")
		Input.action_press("move_right", 1.0)
		await _frames(30)
		if size == 18:
			await _sheet("stack_sway", 4)
		else:
			await _sheet("stack_sway_50", 4)
		_release_move()
		await _frames(90)
		await _shot("stack_%d" % size)
		if size == 18:
			await _place(Vector3(0.0, 0.0, -4.0), 0.0)
			Input.action_press("move_down", 1.0)
			await _until(func() -> bool: return int(carry.get("carried")) < 18)
			_release_move()
			await _until(func() -> bool: return int(carry.get("carried")) > 0 and _pour_in_flight())
			await _shot("deposit")
			await _frames(120)


func _place(at: Vector3, yaw: float) -> void:
	_release_move()
	player.velocity = Vector3.ZERO
	player.global_position = at
	player.rotation.y = yaw
	carry.call("settle_stack")
	player.get_node("CameraRig").set("_placed", false)
	await _frames(2)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _bear_half_sunk() -> bool:
	for bear: Node3D in field.bears:
		if int(bear.get("state")) != 4 or not bear.visible:
			continue
		# Catch the first sink. A later kill already has steaks on the back and hides this beat.
		if bear.position.y < -0.40 and bear.position.y > -1.20:
			return true
	return false


func _burst_in_air_clear() -> bool:
	var cam: Camera3D = player.get_node_or_null("CameraRig") as Camera3D
	if cam == null:
		return false
	var pool_pieces: Array = pool.get("pieces")
	var high: int = 0
	for piece: Node3D in pool_pieces:
		if not piece.visible:
			continue
		if piece.global_position.y < 1.55:
			return false
		if piece.global_position.y > 1.85:
			high += 1
		var meat_at: Vector2 = cam.unproject_position(piece.global_position)
		for bear: Node3D in field.bears:
			if not bear.visible:
				continue
			var bear_at: Vector2 = cam.unproject_position(bear.global_position + Vector3(0.0, 0.8, 0.0))
			if meat_at.distance_to(bear_at) < 78.0:
				return false
	return high >= 1


func _burst_beside_hunter() -> bool:
	var cam: Camera3D = player.get_node_or_null("CameraRig") as Camera3D
	if cam == null:
		return false
	var pool_pieces: Array = pool.get("pieces")
	var seen: int = 0
	for piece: Node3D in pool_pieces:
		if not piece.visible:
			continue
		seen += 1
		if piece.global_position.y < 0.7 or piece.global_position.y > 2.4:
			return false
		var meat_at: Vector2 = cam.unproject_position(piece.global_position)
		for bear: Node3D in field.bears:
			if not bool(bear.get("alive")):
				continue
			var bear_at: Vector2 = cam.unproject_position(bear.global_position + Vector3(0.0, 0.7, 0.0))
			if meat_at.distance_to(bear_at) < 70.0:
				return false
	return seen > 0


func _bear_flashing() -> bool:
	for bear: Node3D in field.bears:
		if float(bear.get("_flash")) > 0.08:
			return true
	return false


func _contact_before_hit() -> void:
	# Stay on the opening fight, and save the frame where the blade is on a cream bear.
	await _until(func() -> bool: return swings >= 1 and int(carry.get("carried")) == 0)
	for _swing: int in 8:
		# The walk sheet can leave a swing already past the blade. Wait for the next one to start.
		await _until(func() -> bool: return not bool(combat.get("swinging")))
		await _until(func() -> bool: return bool(combat.get("swinging")) and not _bear_flashing())
		for _i: int in 28:
			# Contact is damage_at. A spear aimed up the field reads as a stick, so the shaft must cross the bear.
			var swing_t: float = float(combat.get("_elapsed"))
			if swing_t >= float(Config.COMBAT["damage_at"]) - 0.02 and swing_t <= 0.30 and _blade_across_bear():
				return
			if not bool(combat.get("swinging")):
				break
			await process_frame
	push_error("take_shots.gd: the opening strike never put the blade on a cream bear")
	failed = true


func _blade_across_bear() -> bool:
	if not _spear_across() or not _blade_on_bear():
		return false
	var hunter: Node3D = player.get_node_or_null("Hunter") as Node3D
	if hunter == null:
		return false
	var found: Array[Node] = hunter.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return false
	var skel: Skeleton3D = found[0] as Skeleton3D
	var bone: int = skel.find_bone("spear")
	if bone < 0:
		return false
	var pose: Transform3D = skel.global_transform * skel.get_bone_global_pose(bone)
	var tip: Vector3 = pose * Vector3(0.0, -1.46, 0.0)
	var shaft := Vector2(tip.x - pose.origin.x, tip.z - pose.origin.z)
	return absf(shaft.x) > absf(shaft.y) * 1.15


func _spear_across() -> bool:
	var hunter: Node3D = player.get_node_or_null("Hunter") as Node3D
	if hunter == null:
		return false
	var found: Array[Node] = hunter.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return false
	var skel: Skeleton3D = found[0] as Skeleton3D
	var bone: int = skel.find_bone("spear")
	if bone < 0:
		return false
	var pose: Transform3D = skel.global_transform * skel.get_bone_global_pose(bone)
	var tip: Vector3 = pose * Vector3(0.0, -1.46, 0.0)
	var shaft := Vector2(tip.x - pose.origin.x, tip.z - pose.origin.z)
	return absf(shaft.x) > 1.05 and tip.y > 0.45 and tip.y < 1.35


func _pour_in_flight() -> bool:
	var deposit: Node = main.get_node_or_null("Deposit")
	var fire: Node3D = main.get_node_or_null("Fire1") as Node3D
	if deposit == null or fire == null:
		return false
	for child: Node in deposit.get_children():
		if not (child is MeshInstance3D):
			continue
		var bit: MeshInstance3D = child as MeshInstance3D
		if not bit.visible or bit.mesh == null:
			continue
		# Catch the steak as it arrives, not while it is still leaving the tower.
		var flat: float = Vector2(bit.global_position.x - fire.global_position.x, bit.global_position.z - fire.global_position.z).length()
		if flat < 1.7 and bit.global_position.y > 0.85 and bit.global_position.y < 2.1:
			return true
	return false


func _pour_over_fire() -> bool:
	var deposit: Node = main.get_node_or_null("Deposit")
	var fire: Node3D = main.get_node_or_null("Fire1") as Node3D
	var cam: Camera3D = player.get_node_or_null("CameraRig") as Camera3D
	if deposit == null or fire == null or cam == null:
		return false
	# Height projects up the path, so judge the pour on screen, beside the flame.
	var flame: Vector2 = cam.unproject_position(fire.global_position + Vector3(0.0, 0.9, 0.0))
	var near_fire: bool = false
	var high: bool = false
	for child: Node in deposit.get_children():
		if not (child is MeshInstance3D):
			continue
		var bit: MeshInstance3D = child as MeshInstance3D
		if not bit.visible or bit.mesh == null:
			continue
		var at: Vector2 = cam.unproject_position(bit.global_position)
		if at.distance_to(flame) < 160.0 and bit.global_position.y > 0.85 and bit.global_position.y < 2.2:
			near_fire = true
		if bit.global_position.y > 2.6:
			high = true
	return near_fire and not high


func _blade_on_bear() -> bool:
	var hunter: Node3D = player.get_node_or_null("Hunter") as Node3D
	if hunter == null:
		return false
	var found: Array[Node] = hunter.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return false
	var skel: Skeleton3D = found[0] as Skeleton3D
	var bone: int = skel.find_bone("spear")
	if bone < 0:
		return false
	var pose: Transform3D = skel.global_transform * skel.get_bone_global_pose(bone)
	var tip: Vector3 = pose * Vector3(0.0, -1.46, 0.0)
	for bear: Node3D in field.bears:
		if not bool(bear.get("alive")):
			continue
		var planar: float = Vector2(tip.x - bear.global_position.x, tip.z - bear.global_position.z).length()
		if planar < 1.45 and tip.y > 0.35:
			return true
	return false


func _bear_beside() -> bool:
	var best: Node3D = null
	var best_d: float = 8.0
	for bear: Node3D in field.bears:
		if not bool(bear.get("alive")):
			continue
		var dist: float = player.global_position.distance_to(bear.global_position)
		if dist < best_d:
			best_d = dist
			best = bear
	if best == null:
		return false
	return absf(best.global_position.x - player.global_position.x) > 1.05


func _facing_bear() -> bool:
	var best: Node3D = null
	var best_d: float = 8.0
	for bear: Node3D in field.bears:
		if not bool(bear.get("alive")):
			continue
		var dist: float = player.global_position.distance_to(bear.global_position)
		if dist < best_d:
			best_d = dist
			best = bear
	if best == null:
		return false
	var flat := Vector3(best.global_position.x - player.global_position.x, 0.0, best.global_position.z - player.global_position.z)
	if flat.length_squared() < 0.0001:
		return false
	var desired: float = atan2(flat.x, flat.z)
	return absf(wrapf(player.rotation.y - desired, -PI, PI)) < 0.22


func _in_drop_zone() -> bool:
	var zone: Vector3 = Config.MAP["drop_zone"]
	var dx: float = player.global_position.x - zone.x
	var dz: float = player.global_position.z - zone.z
	var radius: float = float(Config.MAP["drop_radius"])
	return dx * dx + dz * dz <= radius * radius


func _until(done: Callable) -> void:
	for _i: int in 2400:
		if done.call():
			return
		await process_frame
	push_error("take_shots.gd: waited 40 s for a moment that never came")
	failed = true


func _shot(stem: String) -> void:
	var img: Image = await _grab()
	if img == null:
		return
	var path: String = "%s/%s_%dx%d.png" % [out_dir, stem, width, height]
	img.save_png(path)
	print("shot ", path, " t=%.2f carried=%d at=%.2f,%.2f" % [elapsed, int(carry.get("carried")), player.global_position.x, player.global_position.z])


## 12 frames over one second, cropped around the hunter so the motion stays readable.
func _sheet(stem: String, release_at: int = -1) -> void:
	var tile := Vector2i(360, 400) if release_at < 0 else Vector2i(300, 480)
	var sheet: Image = null
	for i: int in 12:
		if i == release_at:
			_release_move()
		var img: Image = await _grab()
		if img == null:
			return
		if sheet == null:
			sheet = Image.create(tile.x * 4, tile.y * 3, false, img.get_format())
		var crop := Vector2i(int(width * (0.75 if release_at < 0 else 0.9)), 0)
		crop.y = crop.x * tile.y / tile.x
		var top: int = clampi(height / 2 - int(crop.y * (0.62 if release_at < 0 else 0.8)), 0, height - crop.y)
		var part: Image = img.get_region(Rect2i((width - crop.x) / 2, top, crop.x, crop.y))
		part.resize(tile.x, tile.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(part, Rect2i(Vector2i.ZERO, tile), Vector2i((i % 4) * tile.x, (i / 4) * tile.y))
		await _frames(5)
	var path: String = "%s/%s_%dx%d_sheet.png" % [out_dir, stem, width, height]
	sheet.save_png(path)
	print("sheet ", path)


## Hold the game still while the software renderer draws exactly this frame.
func _grab() -> Image:
	paused = true
	RenderingServer.render_loop_enabled = true
	# llvmpipe can hand back an older picture unless this frame is drawn now.
	RenderingServer.force_draw(false)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	paused = false
	if img == null or img.is_empty():
		push_error("take_shots.gd: could not read viewport image")
		failed = true
		return null
	return img
