extends SceneTree
## Windowed screenshot tool. Headless cannot draw (SPEC.md 16.3).
##   xvfb-run ... godot --path . --fixed-fps 60 -s tools/shots/take_shots.gd -- width=1080 height=1920

var width: int = 1080
var height: int = 1920
var out_dir: String = "res://reports/shots"
var waited: int = 0
var main: Node = null
var player: CharacterBody3D = null
var sheet_frames: Array[Image] = []
var swing_frames: Array[Image] = []
var failed: bool = false
var staged_bear: Node3D = null
var hit_saved: bool = false
var death_saved: bool = false
var drop_saved: bool = false
var pickup_saved: bool = false
var deposit_saved: bool = false
var swing_saved: bool = false
var swing_sheet_started: int = 0
var swing_sheet_saved: bool = false
var death_started: int = 0
var sway_started_at: int = 0
var full_tag_saved: bool = false
var stack5_saved: bool = false
var stack18_saved: bool = false
var stack50_saved: bool = false
var sway_started: bool = false
var pending_stem: String = ""
var pending_frames: int = 0
var flash_held: int = 0
var first_saved: bool = false
var forest_saved: bool = false
var field_saved: bool = false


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
	var deposit: Node = main.get_node_or_null("Deposit")
	if deposit != null:
		deposit.set_process(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))


func _process(_delta: float) -> bool:
	if main == null:
		return false
	waited += 1
	if pending_frames > 0:
		pending_frames -= 1
		if waited > 96 and waited < 250:
			_hold_swing_stage()
		if pending_stem.begins_with("full_tag") or pending_stem.begins_with("stack_"):
			_hide_loose_meat()
			_face_stack_to_camera()
			_settle_stack()
		if pending_frames == 0:
			_save_shot(pending_stem)
			_mark_saved(pending_stem)
			pending_stem = ""
	if waited == 6:
		_queue_shot("first_second_%dx%d" % [width, height])
	if waited == 14 and first_saved and player != null:
		player.global_position = Vector3(9.2, 0.0, -8.4)
		player.rotation.y = PI
		player.velocity = Vector3.ZERO
		_snap_camera()
	if waited == 16:
		Input.action_press("move_up", 1.0)
	if waited >= 16 and waited <= 71 and (waited - 16) % 5 == 0:
		_grab_sheet_frame(sheet_frames)
	if waited == 76:
		Input.action_release("move_up")
		_save_contact_sheet("hunter_walk_%dx%d" % [width, height])
	if waited == 78 and player != null:
		player.global_position = Vector3(9.0, 0.0, -11.6)
		player.rotation.y = PI
		player.velocity = Vector3.ZERO
		_clear_field_puffs()
		_snap_camera()
	if waited == 82:
		_queue_shot("north_forest_%dx%d" % [width, height])
	if forest_saved and not field_saved and player != null:
		var first_field_stand: bool = player.global_position.z > -10.6
		player.global_position = Vector3(0.0, 0.0, -10.4)
		player.rotation.y = PI
		player.velocity = Vector3.ZERO
		_clear_field_puffs()
		_hold_field(false)
		if first_field_stand:
			_snap_camera()
	if forest_saved and not field_saved and pending_frames == 0:
		_queue_shot("bear_field_%dx%d" % [width, height])
	if field_saved and waited >= 96 and staged_bear == null:
		_hold_field(true)
		_set_carry_active(false)
		_stage_swing()
		_snap_camera()
	if staged_bear != null and waited < 250:
		_hold_swing_stage()
	if staged_bear != null and death_started == 0:
		_hide_loose_meat()
	if staged_bear != null and not swing_saved and pending_frames == 0 and waited >= 100:
		_set_combat_capture_hold(true)
		_pose_swing(0.22)
		_queue_shot("mid_swing_%dx%d" % [width, height])
	if swing_saved and not hit_saved and pending_frames == 0:
		_set_combat_capture_hold(true)
		_pose_swing(0.37)
		_flash_staged_bear()
		_queue_shot("bear_hit_%dx%d" % [width, height])
	if hit_saved and swing_sheet_started == 0:
		_unfreeze_hunter_pose()
		_set_combat_capture_hold(false)
		_hold_field(true)
		swing_frames.clear()
		swing_sheet_started = waited
	if swing_sheet_started > 0 and waited >= swing_sheet_started and waited <= swing_sheet_started + 55 and (waited - swing_sheet_started) % 5 == 0:
		_grab_sheet_frame(swing_frames)
	if swing_sheet_started > 0 and waited >= swing_sheet_started + 56 and not swing_sheet_saved:
		_save_contact_sheet_from(swing_frames, "hunter_swing_%dx%d" % [width, height])
		swing_sheet_saved = true
	if waited >= 220 and hit_saved and not swing_sheet_saved:
		_save_contact_sheet_from(swing_frames, "hunter_swing_%dx%d" % [width, height])
		swing_sheet_saved = true
	if swing_sheet_saved and not death_started:
		_restage_if_dead()
		_hide_loose_meat()
		_kill_staged_bear()
		_snap_camera()
		swing_frames.clear()
		death_started = waited
	if death_started > 0 and waited >= death_started and waited <= death_started + 55 and (waited - death_started) % 5 == 0:
		_grab_sheet_frame(swing_frames)
	if death_started > 0 and not death_saved and waited >= death_started + 3 and _meat_peak() > 1.75:
		_pose_swing(0.42)
		_queue_shot("bear_death_%dx%d" % [width, height])
	if death_started > 0 and waited == death_started + 58:
		if not death_saved:
			_queue_shot("bear_death_%dx%d" % [width, height])
		_save_contact_sheet_from(swing_frames, "bear_death_%dx%d" % [width, height])
		swing_frames.clear()
	if death_started > 0 and not drop_saved and waited >= death_started + 1 and _meat_peak() > 1.85:
		_queue_shot("meat_drop_%dx%d" % [width, height])
	if death_started > 0 and waited == death_started + 74:
		if not drop_saved:
			_queue_shot("meat_drop_%dx%d" % [width, height])
		_clear_bears_for_carry()
		_set_carry_active(false)
		_stand_near_meat(1.15)
		_snap_camera()
	if drop_saved and waited >= 268 and not pickup_saved and player != null and not _meat_is_flying():
		_set_carry_active(true)
		_stand_near_meat(1.15)
		_snap_camera()
	if drop_saved and waited > 268 and waited < 380 and not pickup_saved and not _meat_is_flying():
		_stand_near_meat(1.15)
	if drop_saved and not pickup_saved and waited > 268 and _meat_is_mid_flight() and _carried() >= 1:
		_face_stack_to_camera()
		_settle_stack()
		_freeze_pickup_flight()
		_queue_shot("meat_pickup_%dx%d" % [width, height])
	if waited == 380:
		if not pickup_saved:
			_queue_shot("meat_pickup_%dx%d" % [width, height])
	if waited == 392:
		_set_carry_active(true)
		_fill_the_stack()
	if waited > 392 and not stack5_saved:
		_stand_on_next_meat()
	if not full_tag_saved and waited >= 450 and (_stack_is_full() or waited >= 620):
		_hide_loose_meat()
		_face_stack_to_camera()
		_settle_stack()
		_queue_shot("full_tag_%dx%d" % [width, height])
	if full_tag_saved and not stack5_saved and waited >= 458:
		_hide_loose_meat()
		_face_stack_to_camera()
		_settle_stack()
		_queue_shot("stack_5_%dx%d" % [width, height])
	if stack5_saved and not stack18_saved:
		_stand_on_next_meat()
	if stack5_saved and not stack18_saved and waited >= 680 and (_stack_is_full() or waited >= 860):
		_hide_loose_meat()
		_face_stack_to_camera()
		_settle_stack()
		_queue_shot("stack_18_%dx%d" % [width, height])
	if stack18_saved and not stack50_saved:
		_stand_on_next_meat()
	if stack18_saved and not stack50_saved and waited >= 920 and (_stack_is_full() or waited >= 1180):
		_hide_loose_meat()
		_face_stack_to_camera()
		_settle_stack()
		_queue_shot("stack_50_%dx%d" % [width, height])
	if stack50_saved and not sway_started:
		_hide_loose_meat()
		sheet_frames.clear()
		_stand_for_sway()
		_snap_camera()
		sway_started = true
		sway_started_at = waited
	if sway_started and waited == sway_started_at + 4:
		_stand_for_sway()
		_snap_camera()
		Input.action_press("move_left", 1.0)
	if sway_started and waited >= sway_started_at + 6 and waited <= sway_started_at + 61 and (waited - sway_started_at - 6) % 5 == 0:
		_grab_sheet_frame(sheet_frames)
	if sway_started and waited == sway_started_at + 62:
		Input.action_release("move_left")
		_save_contact_sheet("stack_sway_%dx%d" % [width, height])
	if sway_started and waited == sway_started_at + 72:
		_stage_deposit()
		_snap_camera()
	if sway_started and waited > sway_started_at + 72:
		_hold_deposit_stage()
	if sway_started and not deposit_saved and waited >= sway_started_at + 88 and _carried() <= 10 and _pour_airborne() >= 3 and _pour_peak() > 1.4:
		_queue_shot("deposit_%dx%d" % [width, height])
	if sway_started and waited == sway_started_at + 160:
		if not deposit_saved:
			_queue_shot("deposit_%dx%d" % [width, height])
		elif pending_frames == 0:
			quit(1 if failed else 0)
	if sway_started and deposit_saved and pending_frames == 0 and waited > sway_started_at + 160:
		quit(1 if failed else 0)
	return false


func _queue_shot(stem: String) -> void:
	if pending_frames > 0:
		return
	pending_stem = stem
	pending_frames = 5


func _mark_saved(stem: String) -> void:
	if stem.begins_with("first_second_"):
		first_saved = true
	elif stem.begins_with("north_forest_"):
		forest_saved = true
	elif stem.begins_with("bear_field_"):
		field_saved = true
	elif stem.begins_with("mid_swing_"):
		swing_saved = true
	elif stem.begins_with("bear_hit_"):
		hit_saved = true
	elif stem.begins_with("bear_death_"):
		death_saved = true
	elif stem.begins_with("meat_drop_"):
		drop_saved = true
	elif stem.begins_with("meat_pickup_"):
		pickup_saved = true
		_unfreeze_pickup_flight()
	elif stem.begins_with("full_tag_"):
		full_tag_saved = true
	elif stem.begins_with("stack_5_"):
		stack5_saved = true
		_set_capacity(18)
		_fill_the_stack()
	elif stem.begins_with("stack_18_"):
		stack18_saved = true
		_set_capacity(50)
		_fill_the_stack()
	elif stem.begins_with("stack_50_"):
		stack50_saved = true
	elif stem.begins_with("deposit_"):
		deposit_saved = true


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
		other.visible = false
		other.global_position = Vector3(-20.0 - float(i), -4.0, -20.0)
	staged_bear = bear
	bear.global_position = Vector3(-0.95, 0.0, -19.28)
	player.global_position = Vector3(0.52, 0.0, -16.70)
	player.rotation.y = atan2(-1.47, -2.58)
	# Leave the field running so flash, squash and the death sink still step.
	# _hold_swing_stage keeps this same bear in place.


func _restage_if_dead() -> void:
	if staged_bear != null and staged_bear.alive:
		return
	_stage_swing()


func _kill_staged_bear() -> void:
	if main == null:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field == null:
		return
	var bear: Node3D = staged_bear
	if bear == null:
		bear = _living_bear(field)
	if bear != null and bear.alive:
		field.kill_bear(bear)
	if player != null:
		player.global_position = Vector3(1.55, 0.0, -16.15)
		player.rotation.y = PI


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
		bear.global_position = Vector3(-18.0 - float(i), -4.0, -26.0)


func _stand_on_meat() -> void:
	_stand_near_meat(0.0)


func _stand_on_next_meat() -> void:
	_stand_near_meat(0.35, true)


func _stand_near_meat(gap: float = 1.45, settled_only: bool = false) -> void:
	if player == null or main == null:
		return
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool == null:
		return
	var best: Node3D = null
	var best_d: float = INF
	var velocities: Variant = pool.get("_vel")
	var index: int = 0
	for piece: Node3D in pool.pieces:
		if not piece.visible:
			index += 1
			continue
		if settled_only and velocities is PackedVector3Array:
			var vel: Vector3 = (velocities as PackedVector3Array)[index]
			if vel != Vector3.ZERO:
				index += 1
				continue
		var dx: float = piece.global_position.x - player.global_position.x
		var dz: float = piece.global_position.z - player.global_position.z
		var d: float = dx * dx + dz * dz
		if d < best_d:
			best_d = d
			best = piece
		index += 1
	if best != null:
		player.global_position = Vector3(best.global_position.x, player.global_position.y, best.global_position.z + gap)


func _hide_loose_meat() -> void:
	if main == null:
		return
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool != null and pool.has_method("clear_loose"):
		pool.call("clear_loose")


func _stage_deposit() -> void:
	if player == null or main == null:
		return
	var state: Node = root.get_node_or_null("GameState")
	if state != null:
		state.call("set_capacity", 18)
	var carry: Node = main.get_node_or_null("Carry")
	player.global_position = Vector3(0.0, 0.0, 0.0)
	player.velocity = Vector3.ZERO
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool != null and pool.has_method("clear_loose"):
		pool.call("clear_loose")
	if carry != null:
		carry.set("carried", 18)
		carry.call("step", 0.016)
		var events: Node = root.get_node_or_null("Events")
		if events != null:
			events.stack_changed.emit(18, 18)
	var deposit: Node = main.get_node_or_null("Deposit")
	if deposit != null:
		deposit.set_process(true)


func _hold_deposit_stage() -> void:
	if player == null:
		return
	player.global_position = Vector3(0.0, 0.0, 0.0)
	player.velocity = Vector3.ZERO


func _pour_peak() -> float:
	if main == null:
		return 0.0
	var deposit: Node = main.get_node_or_null("Deposit")
	if deposit == null:
		return 0.0
	var peak: float = 0.0
	for child: Node in deposit.get_children():
		var piece: Node3D = child as Node3D
		if piece != null and piece.visible and piece.name.begins_with("Pour_"):
			peak = maxf(peak, piece.global_position.y)
	return peak


func _pour_airborne() -> int:
	if main == null:
		return 0
	var deposit: Node = main.get_node_or_null("Deposit")
	if deposit == null:
		return 0
	var count: int = 0
	for child: Node in deposit.get_children():
		var piece: Node3D = child as Node3D
		if piece != null and piece.visible and piece.name.begins_with("Pour_") and piece.global_position.y > 0.55:
			count += 1
	return count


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


func _staged_is_flashing() -> bool:
	if staged_bear == null:
		return false
	var mesh: MeshInstance3D = _first_mesh(staged_bear)
	return mesh != null and mesh.material_overlay != null


func _staged_is_sinking() -> bool:
	return staged_bear != null and not staged_bear.alive and staged_bear.position.y < -0.22


func _staged_is_popping() -> bool:
	if staged_bear == null or staged_bear.alive:
		return false
	return staged_bear.scale.y < 0.92 and staged_bear.scale.y > 0.35


func _carried() -> int:
	if main == null:
		return 0
	var carry: Node = main.get_node_or_null("Carry")
	if carry == null:
		return 0
	return int(carry.get("carried"))


func _stack_is_full() -> bool:
	var state: Node = root.get_node_or_null("GameState")
	if state == null:
		return false
	return _carried() >= int(state.get("capacity"))


func _meat_burst_is_clear() -> bool:
	return _meat_peak() > 1.55


func _meat_peak() -> float:
	if main == null:
		return 0.0
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool == null:
		return 0.0
	var peak: float = 0.0
	for piece: Node3D in pool.pieces:
		if piece.visible:
			peak = maxf(peak, piece.global_position.y)
	return peak


func _meat_is_flying() -> bool:
	if main == null:
		return false
	var pool: Node = main.get_node_or_null("MeatPool")
	if pool == null:
		return false
	return int(pool.call("flying_count")) > 0


func _meat_is_airborne() -> bool:
	return _meat_is_flying() and _meat_peak() > 0.55


func _meat_is_mid_flight() -> bool:
	if not _meat_is_flying() or player == null:
		return false
	return _meat_peak() > 0.45


func _swing_is_winding() -> bool:
	if player == null or _staged_is_flashing():
		return false
	var combat: Node = player.get_node_or_null("Combat")
	if combat == null or not bool(combat.get("swinging")):
		return false
	var elapsed: float = float(combat.get("_elapsed"))
	var damage_at: float = float(Config.COMBAT["damage_at"])
	# Peak coil sits just before damage_at. Freeze immediately so the five-frame save cannot land on the hit.
	return elapsed >= 0.13 and elapsed <= damage_at - 0.01


func _swing_is_striking() -> bool:
	if player == null:
		return false
	var combat: Node = player.get_node_or_null("Combat")
	if combat == null or not bool(combat.get("swinging")):
		return false
	var elapsed: float = float(combat.get("_elapsed"))
	var damage_at: float = float(Config.COMBAT["damage_at"])
	return elapsed >= damage_at + 0.02 and elapsed <= damage_at + 0.08


func _hunter_anim() -> AnimationPlayer:
	if player == null:
		return null
	return _find_anim(player.get_node_or_null("Hunter"))


func _find_anim(node: Node) -> AnimationPlayer:
	if node == null:
		return null
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child: Node in node.get_children():
		var found: AnimationPlayer = _find_anim(child)
		if found != null:
			return found
	return null


func _pose_swing(clip_time: float) -> void:
	if player == null:
		return
	player.set("swinging", true)
	player.set("_playing", "swing")
	var anim: AnimationPlayer = _hunter_anim()
	if anim == null or not anim.has_animation("swing"):
		return
	anim.speed_scale = 1.0
	anim.play("swing")
	anim.seek(clip_time, true)
	anim.speed_scale = 0.0


func _flash_staged_bear() -> void:
	if staged_bear == null or not staged_bear.alive:
		return
	var from: Vector3 = player.global_position if player != null else staged_bear.global_position
	staged_bear.take_hit(1, from)
	var events: Node = root.get_node_or_null("Events")
	if events != null:
		events.bear_hit.emit(staged_bear, staged_bear.global_position)
	if main == null:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field != null:
		field.set_process(true)
		if field.has_method("step"):
			field.call("step", 0.05)


func _freeze_hunter_pose() -> void:
	var anim: AnimationPlayer = _hunter_anim()
	if anim != null:
		anim.speed_scale = 0.0


func _unfreeze_hunter_pose() -> void:
	var anim: AnimationPlayer = _hunter_anim()
	if anim != null:
		anim.speed_scale = 1.0


func _set_combat_capture_hold(on: bool) -> void:
	if player == null:
		return
	var combat: Node = player.get_node_or_null("Combat")
	if combat != null:
		combat.set_process(not on)
		combat.set_physics_process(not on)
	if main == null or waited >= 176:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field != null:
		field.set_process(not on)


func _hold_field(on: bool) -> void:
	if main == null:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field != null:
		field.set_process(on)
	if player == null:
		return
	var combat: Node = player.get_node_or_null("Combat")
	if combat != null:
		combat.set_process(on)
		combat.set_physics_process(on)


func _clear_field_puffs() -> void:
	if main == null:
		return
	var field: Node = main.get_node_or_null("BearField")
	if field != null and field.has_method("clear_puffs"):
		field.call("clear_puffs")


func _freeze_pickup_flight() -> void:
	if main == null:
		return
	var pool: Node = main.get_node_or_null("MeatPool")
	var carry: Node = main.get_node_or_null("Carry")
	if pool != null:
		pool.set_process(false)
	if carry != null:
		carry.set_process(false)


func _unfreeze_pickup_flight() -> void:
	if main == null:
		return
	var pool: Node = main.get_node_or_null("MeatPool")
	var carry: Node = main.get_node_or_null("Carry")
	if pool != null:
		pool.set_process(true)
	if carry != null:
		carry.set_process(true)


func _settle_stack() -> void:
	if main == null:
		return
	var carry: Node = main.get_node_or_null("Carry")
	if carry != null and carry.has_method("settle_stack"):
		carry.call("settle_stack")
		carry.call("step", 0.016)


func _face_stack_to_camera() -> void:
	if player == null:
		return
	# Yaw PI faces north, so the camera on +Z sees the tower on the hunter's back.
	player.rotation.y = PI
	player.velocity = Vector3.ZERO


func _stand_for_sway() -> void:
	if player == null:
		return
	player.global_position = Vector3(2.2, 0.0, -18.0)
	player.rotation.y = -PI * 0.5
	player.velocity = Vector3.ZERO


func _snap_camera() -> void:
	if player == null:
		return
	var cam: Node = player.get_node_or_null("CameraRig")
	if cam != null:
		cam.set("_placed", false)


func _set_carry_active(on: bool) -> void:
	if main == null:
		return
	var carry: Node = main.get_node_or_null("Carry")
	if carry != null:
		carry.set_process(on)


func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = _first_mesh(child)
		if found != null:
			return found
	return null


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
	for i: int in field.bears.size():
		var other: Node3D = field.bears[i]
		if other == staged_bear:
			continue
		other.visible = false
		other.global_position = Vector3(-20.0 - float(i), -4.0, -20.0)
	if staged_bear != null and staged_bear.alive:
		if waited < 176:
			staged_bear.hp = 99
		staged_bear.global_position = Vector3(-0.95, 0.0, -19.28)
		player.global_position = Vector3(0.52, 0.0, -16.70)
		player.rotation.y = atan2(-1.47, -2.58)
		player.velocity = Vector3.ZERO
		return
	if player != null and waited < 250:
		player.global_position = Vector3(1.55, 0.0, -16.15)
		player.rotation.y = PI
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


func _grab_sheet_frame(frames: Array[Image]) -> void:
	var img: Image = _grab()
	if img == null:
		return
	img.resize(270, int(270.0 * float(height) / float(width)), Image.INTERPOLATE_BILINEAR)
	frames.append(img)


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
