extends Node3D
## Loose meat. Pieces are created once and reused. SPEC 6.5 and 9.2.

const Steak := preload("res://src/systems/steak.gd")

var pieces: Array[Node3D] = []
var flight_target: Vector3 = Vector3.ZERO
var _shadows: Array[MeshInstance3D] = []

var _vel: PackedVector3Array = PackedVector3Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _bounces: PackedInt32Array = PackedInt32Array()
var _live: PackedByteArray = PackedByteArray()
var _flying: PackedByteArray = PackedByteArray()
var _fly_t: PackedFloat32Array = PackedFloat32Array()
var _fly_from: PackedVector3Array = PackedVector3Array()
var _burst_side: PackedVector3Array = PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var _cursor: int = 0
var _arrivals: int = 0
var _hunter_at: Vector3 = Vector3.ZERO
var _has_hunter: bool = false
var _room: int = 0
var _burst_at: Vector3 = Vector3.ZERO
var _has_burst: bool = false
var _stagger: float = 0.0


func _ready() -> void:
	_rng.seed = 3101
	_build_pool()
	Events.bear_died.connect(_on_bear_died)


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	var gravity: float = float(Config.CARRY["gravity"])
	var lifetime: float = float(Config.CARRY["lifetime"])
	var fade_time: float = float(Config.CARRY["fade_time"])
	var rest_y: float = float(Config.CARRY["rest_y"])
	var bounce: float = float(Config.CARRY["bounce"])
	var slide: float = float(Config.CARRY["slide"])
	var spin: float = float(Config.CARRY["spin"])
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	var flight: float = float(Config.CARRY["flight"])
	var arc: float = float(Config.CARRY["flight_arc"])
	var tumble: float = float(Config.CARRY["tumble"])
	var pop_time: float = float(Config.CARRY["burst_pop_time"])
	_stagger = maxf(_stagger - delta, 0.0)
	for i: int in pieces.size():
		if _live[i] == 0:
			_shadows[i].visible = false
			continue
		_age[i] += delta
		if _age[i] >= lifetime and _flying[i] == 0:
			_hide(i)
			continue
		var piece: Node3D = pieces[i]
		if _flying[i] == 1:
			_fly_t[i] += delta
			if _fly_t[i] < 0.0:
				continue
			var u: float = clampf(_fly_t[i] / flight, 0.0, 1.0)
			var pos: Vector3 = _fly_from[i].lerp(flight_target, u)
			pos.y += sin(u * PI) * arc
			var away := Vector3(_fly_from[i].x - _hunter_at.x, 0.0, _fly_from[i].z - _hunter_at.z)
			if away.length() > 0.05:
				pos += away.normalized() * sin(u * PI) * float(Config.CARRY["flight_side"])
			piece.global_position = pos
			piece.rotation.x = float(Config.CARRY["rest_tilt"])
			piece.rotation.z = 0.0
			piece.rotation.y += delta * spin
			var fly_scale: float = meat_scale * float(Config.CARRY["fly_scale"])
			piece.scale = Vector3(fly_scale, fly_scale, fly_scale)
			_place_shadow(i, piece)
			if u >= 1.0:
				_arrivals += 1
				_hide(i)
			continue
		var vel: Vector3 = _vel[i]
		if _bounces[i] < 2:
			vel.y -= gravity * delta
			piece.global_position += vel * delta
			# Bow the fountain off the hunter so the steaks leave the corpse in view.
			if _has_hunter and _age[i] < 0.28 and _burst_side[i].length_squared() > 0.01:
				var side_gap: float = absf(piece.global_position.x - _hunter_at.x)
				if side_gap < float(Config.CARRY["land_beside"]):
					piece.global_position += _burst_side[i] * float(Config.CARRY["burst_bow"]) * delta
			piece.rotation.x = float(Config.CARRY["rest_tilt"])
			piece.rotation.y += delta * spin
			piece.rotation.z = sin(_age[i] * 12.0) * tumble * 0.35 * (1.0 - float(_bounces[i]) * 0.7)
			if piece.global_position.y <= rest_y and vel.y < 0.0:
				piece.global_position.y = rest_y
				if _bounces[i] == 0:
					vel = Vector3(vel.x * slide, -vel.y * bounce, vel.z * slide)
					_bounces[i] = 1
				else:
					vel = Vector3.ZERO
					_bounces[i] = 2
					piece.rotation.z = 0.0
					piece.rotation.y = 0.0
					piece.rotation.x = float(Config.CARRY["rest_tilt"])
			_vel[i] = vel
		if _flying[i] == 0 and _age[i] >= 0.08:
			# Leave the corpse first, then keep every steak off a bear, including in the air.
			_clear_bears(piece)
		if _flying[i] == 0 and (_bounces[i] >= 1 or piece.global_position.y < 2.15):
			_clear_bears(piece)
			_keep_in_magnet(piece)
			_keep_off_feet(piece)
			_keep_in_field(piece)
			# Bears and the magnet both move a steak. Clear the fur, then keep the field.
			_clear_bears(piece)
			_keep_in_field(piece)
			# The bear clear can shove a leftover back onto the boots. Feet are the last word.
			_keep_off_feet(piece)
		var shown: float = meat_scale
		if _age[i] < pop_time:
			shown *= lerpf(0.4, 1.0, _age[i] / pop_time)
		var fade_left: float = lifetime - _age[i]
		if fade_left < fade_time:
			shown = meat_scale * maxf(fade_left / fade_time, 0.0)
		piece.scale = Vector3(shown, shown, shown)
		_place_shadow(i, piece)


func _clear_bears(piece: Node3D) -> void:
	var clear: float = float(Config.CARRY["bear_clear"])
	if _min_bear_gap(piece.global_position) >= clear:
		return
	var spot: Vector3 = _clear_spot(piece.global_position)
	piece.global_position.x = spot.x
	piece.global_position.z = spot.z


## A spot at least bear_clear from every bear that is still on the snow, kept in the field and inside the magnet.
func _clear_spot(at: Vector3) -> Vector3:
	var clear: float = float(Config.CARRY["bear_clear"])
	var spot: Vector3 = _hold_in_play(at)
	if _min_bear_gap(spot) >= clear:
		return spot
	var field: Node = get_parent().get_node_or_null("BearField") if get_parent() != null else null
	if field == null:
		return spot
	# Push off the nearest bear until the gap holds. A packed field can hide every sampled ring.
	for _step: int in 10:
		var nearest: Node3D = _nearest_block(spot)
		if nearest == null:
			return spot
		var away := Vector3(spot.x - nearest.global_position.x, 0.0, spot.z - nearest.global_position.z)
		if away.length() < 0.05:
			away = Vector3(1.0, 0.0, 0.35)
		spot = nearest.global_position + away.normalized() * clear
		spot.y = at.y
		spot = _hold_in_play(spot)
		if _has_hunter:
			var side_at: float = at.x - _hunter_at.x
			var side_spot: float = spot.x - _hunter_at.x
			if side_at * side_spot < 0.0 and absf(side_at) > 0.2:
				spot.x = _hunter_at.x + side_at
				spot = _hold_in_play(spot)
		if _min_bear_gap(spot) >= clear:
			return spot
	return spot


func _field_south() -> float:
	var edge: float = float(Config.MAP["field_a_max_z"])
	# While the hunter is still in the field, leftovers stay near the kill.
	# Once the hunter walks home, leftovers sit deeper so the path stays clear.
	if _has_hunter and _room <= 0 and _hunter_at.z > edge:
		return edge - float(Config.CARRY["path_clear"])
	return edge - 1.4


func _keep_in_field(piece: Node3D) -> void:
	var south: float = _field_south()
	if piece.global_position.z > south and piece.global_position.z < -5.4:
		var cand: Vector3 = piece.global_position
		cand.z = south
		# A field clamp that lands on a bear is worse than a steak near the path.
		if _min_bear_gap(cand) >= float(Config.CARRY["bear_clear"]):
			piece.global_position.z = south
		else:
			for side: float in [1.6, -1.6, 2.8, -2.8]:
				cand.x = piece.global_position.x + side
				if _min_bear_gap(cand) >= float(Config.CARRY["bear_clear"]):
					piece.global_position.x = cand.x
					piece.global_position.z = south
					break
	_slide_off_path(piece)


func _slide_off_path(piece: Node3D) -> void:
	# A full hunter walking home should not see leftovers sitting on the path.
	if not _has_hunter or _room > 0 or _hunter_at.z <= float(Config.MAP["field_a_max_z"]):
		return
	var side: float = float(Config.CARRY["path_side"])
	if piece.global_position.z < float(Config.MAP["field_a_max_z"]) and absf(piece.global_position.x) < side:
		var cand: Vector3 = piece.global_position
		cand.x = side if piece.global_position.x >= 0.0 else -side
		if _min_bear_gap(cand) >= float(Config.CARRY["bear_clear"]):
			piece.global_position.x = cand.x


func _keep_off_feet(piece: Node3D) -> void:
	if not _has_hunter or _room > 0:
		return
	var from_hunter := Vector2(piece.global_position.x - _hunter_at.x, piece.global_position.z - _hunter_at.z)
	var foot: float = float(Config.CARRY["foot_clear"])
	if from_hunter.length() >= foot:
		return
	var clear: float = float(Config.CARRY["bear_clear"])
	var south: float = _field_south()
	var north: float = float(Config.MAP["field_a_min_z"]) + 0.4
	var dirs: Array[Vector2] = []
	if from_hunter.length() >= 0.05:
		dirs.append(from_hunter.normalized())
	dirs.append(Vector2(1.0, 0.35).normalized())
	dirs.append(Vector2(-1.0, 0.35).normalized())
	dirs.append(Vector2(1.0, -0.45).normalized())
	dirs.append(Vector2(-1.0, -0.45).normalized())
	dirs.append(Vector2(0.0, -1.0))
	for dir: Vector2 in dirs:
		var cand := Vector3(_hunter_at.x + dir.x * foot, piece.global_position.y, _hunter_at.z + dir.y * foot)
		if cand.z > south or cand.z < north:
			continue
		if absf(cand.x) > float(Config.MAP["field_a_max_x"]) - 0.3:
			continue
		if _min_bear_gap(cand) < clear:
			continue
		piece.global_position.x = cand.x
		piece.global_position.z = cand.z
		return


func _keep_in_magnet(piece: Node3D) -> void:
	if not _has_hunter:
		return
	var from_hunter := Vector2(piece.global_position.x - _hunter_at.x, piece.global_position.z - _hunter_at.z)
	var reach: float = float(Config.CARRY["magnet"]) * 0.92
	var near: float = reach + float(Config.CARRY["bear_clear"])
	if from_hunter.length() <= reach or from_hunter.length() > near or from_hunter.length() < 0.05:
		return
	if _room <= 0:
		return
	var pulled: Vector2 = from_hunter.normalized() * reach
	var cand := Vector3(_hunter_at.x + pulled.x, piece.global_position.y, _hunter_at.z + pulled.y)
	if _min_bear_gap(cand) < float(Config.CARRY["bear_clear"]):
		return
	piece.global_position.x = cand.x
	piece.global_position.z = cand.z


func _hold_in_play(at: Vector3) -> Vector3:
	var held: Vector3 = at
	# Keep a field steak off the path home. Camera-side shoves were parking leftovers on the gate road.
	var south: float = _field_south()
	# Field leftovers stay in the field. The gate road is not a meat shelf.
	if held.z > south and held.z < -5.4:
		held.z = south
	if _has_hunter:
		var from_hunter := Vector2(held.x - _hunter_at.x, held.z - _hunter_at.z)
		var reach: float = float(Config.CARRY["magnet"]) * 0.92
		# Keep the steak off the hunter's feet, on the camera side, then inside the magnet.
		var foot: float = float(Config.CARRY["foot_clear"]) if _room <= 0 else 1.05
		if from_hunter.length() < foot:
			var side_x: float = 1.0 if held.x >= _hunter_at.x else -1.0
			var out := Vector2(side_x, 0.45).normalized()
			if _hunter_at.z + out.y * foot > float(Config.MAP["field_a_max_z"]):
				out = Vector2(side_x, -0.35).normalized()
			held.x = _hunter_at.x + out.x * foot
			held.z = _hunter_at.z + out.y * foot
			from_hunter = Vector2(held.x - _hunter_at.x, held.z - _hunter_at.z)
		# Only pull a steak the hunter can already reach. A far hunter must not vacuum the field.
		var near: float = reach + float(Config.CARRY["bear_clear"])
		if _room > 0 and from_hunter.length() > reach and from_hunter.length() <= near:
			var pulled: Vector2 = from_hunter.normalized() * reach
			var cand := Vector3(_hunter_at.x + pulled.x, held.y, _hunter_at.z + pulled.y)
			if _min_bear_gap(cand) >= float(Config.CARRY["bear_clear"]):
				held.x = cand.x
				held.z = cand.z
		# Foot and magnet moves can walk a steak back onto the path. The field keeps the last word.
		if held.z > south and held.z < -5.4:
			held.z = south
	if _has_hunter and _room <= 0 and _hunter_at.z > float(Config.MAP["field_a_max_z"]):
		var side: float = float(Config.CARRY["path_side"])
		if held.z < float(Config.MAP["field_a_max_z"]) and absf(held.x) < side:
			held.x = side if held.x >= 0.0 else -side
	return held


func _bear_blocks(bear: Node3D) -> bool:
	if not bear.visible:
		return false
	# Dying bears still occupy the snow until they finish sinking.
	return int(bear.get("state")) != 3


func _nearest_block(at: Vector3) -> Node3D:
	var field: Node = get_parent().get_node_or_null("BearField") if get_parent() != null else null
	if field == null:
		return null
	var best: Node3D = null
	var best_gap: float = 999.0
	for bear: Node3D in field.bears:
		if not _bear_blocks(bear):
			continue
		var gap: float = Vector2(at.x - bear.global_position.x, at.z - bear.global_position.z).length()
		if gap < best_gap:
			best_gap = gap
			best = bear
	return best


func _min_bear_gap(at: Vector3) -> float:
	var field: Node = get_parent().get_node_or_null("BearField") if get_parent() != null else null
	if field == null:
		return 999.0
	var best: float = 999.0
	for bear: Node3D in field.bears:
		if not _bear_blocks(bear):
			continue
		var gap: float = Vector2(at.x - bear.global_position.x, at.z - bear.global_position.z).length()
		best = minf(best, gap)
	return best


func steaks_clear_of_bears() -> bool:
	var clear: float = float(Config.CARRY["bear_clear"]) - 0.04
	for i: int in pieces.size():
		if _live[i] == 0 or _flying[i] == 1:
			continue
		if _min_bear_gap(pieces[i].global_position) < clear:
			return false
	return true


func clear_loose() -> void:
	for i: int in pieces.size():
		if _live[i] == 1:
			_hide(i)


func living_count() -> int:
	var n: int = 0
	for i: int in _live.size():
		if _live[i] == 1:
			n += 1
	return n


func _on_bear_died(pos: Vector3) -> void:
	_burst_at = pos
	_has_burst = true
	var count: int = int(Config.BEARS["polar_meat"])
	var centre: float = _rng.randf_range(0.0, TAU)
	var toward := Vector3(_hunter_at.x - pos.x, 0.0, _hunter_at.z - pos.z)
	var away: Vector3 = -toward
	if not _has_hunter or away.length() < 0.2:
		away = Vector3(cos(centre), 0.0, sin(centre))
	away = away.normalized()
	var side_dir: Vector3 = away.rotated(Vector3.UP, PI * 0.5)
	for n: int in count:
		var share: float = float(n) / float(maxi(count - 1, 1))
		var up: float = lerpf(float(Config.CARRY["pop_up_min"]), float(Config.CARRY["pop_up_max"]), share)
		var side_sign: float = share * 2.0 - 1.0
		# Fountain off the corpse and land on open snow beside the hunter.
		var land: Vector3 = pos - away * float(Config.CARRY["land_near"]) + side_dir * float(Config.CARRY["land_side"]) * side_sign
		# Leave the corpse, then arc onto open snow. A start beside the hunter parked the steaks on the hood.
		var start: Vector3 = pos + side_dir * 0.28 * side_sign + Vector3(0.0, float(Config.CARRY["spawn_y"]), 0.0)
		if _has_hunter:
			var from_hunter := Vector3(_hunter_at.x - pos.x, 0.0, _hunter_at.z - pos.z)
			if from_hunter.length() > 0.2 and from_hunter.length() < 6.0:
				# Camera sits on +Z. Start high, beside the hunter and toward the camera, so the fountain stays in view.
				var cam: float = float(Config.CARRY["burst_cam"])
				land = Vector3(_hunter_at.x + float(Config.CARRY["land_beside"]) * side_sign, 0.0, _hunter_at.z + cam)
				start = Vector3(_hunter_at.x + float(Config.CARRY["burst_off"]) * side_sign, float(Config.CARRY["spawn_y"]) + 1.35, _hunter_at.z + cam)
				side_dir = Vector3(side_sign, 0.0, 0.0)
		land = _clear_spot(land)
		var g: float = float(Config.CARRY["gravity"])
		var air: float = (up + sqrt(up * up + 2.0 * g * float(Config.CARRY["spawn_y"]))) / g
		var vel := Vector3((land.x - start.x) / air, up, (land.z - start.z) / air)
		_burst(start, vel, side_dir * side_sign)


func _build_pool() -> void:
	if Steak.mesh() == null:
		push_error("meat_pool.gd: meat.glb is missing")
		return
	var count: int = int(Config.CARRY["loose_limit"])
	_vel.resize(count)
	_age.resize(count)
	_bounces.resize(count)
	_live.resize(count)
	_flying.resize(count)
	_fly_t.resize(count)
	_fly_from.resize(count)
	_burst_side.resize(count)
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	for i: int in count:
		var piece: MeshInstance3D = Steak.make("Meat_%d" % i, meat_scale)
		add_child(piece)
		pieces.append(piece)
		_shadows.append(_make_shadow(i))
		if i == 0:
			_add_glow(piece)
		_set_shown(piece, false)
		_live[i] = 0
		_flying[i] = 0


## A little self-light keeps tumbling steaks red on their shaded side.
func _add_glow(piece: MeshInstance3D) -> void:
	var mesh: Mesh = piece.mesh
	if mesh == null:
		return
	for k: int in mesh.get_surface_count():
		var mat: StandardMaterial3D = mesh.surface_get_material(k) as StandardMaterial3D
		if mat != null and mat.albedo_color.r > mat.albedo_color.g + 0.2:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = float(Config.CARRY["meat_glow"])


func flying_count() -> int:
	var n: int = 0
	for i: int in _flying.size():
		if _flying[i] == 1:
			n += 1
	return n


func highest_flying_y() -> float:
	var best: float = -999.0
	for i: int in pieces.size():
		if _flying[i] == 1 and _fly_t[i] >= 0.0:
			best = maxf(best, pieces[i].global_position.y)
	return best


## True when loose meat is still on the snow near the hunter, bounced or not.
func settled_near(from: Vector3, radius: float) -> bool:
	var radius_sq: float = radius * radius
	for i: int in pieces.size():
		if _live[i] == 0 or _flying[i] == 1:
			continue
		var piece: Node3D = pieces[i]
		var dx: float = piece.global_position.x - from.x
		var dz: float = piece.global_position.z - from.z
		if dx * dx + dz * dz <= radius_sq:
			return true
	return false


func readable_flight() -> bool:
	if not _has_hunter:
		return false
	for i: int in pieces.size():
		if _flying[i] != 1 or _fly_t[i] < 0.0:
			continue
		var piece: Node3D = pieces[i]
		var flight: float = float(Config.CARRY["flight"])
		var u: float = _fly_t[i] / flight
		if u < 0.58 or u > 0.86:
			continue
		var to_stack: float = piece.global_position.distance_to(flight_target)
		var from_start: float = piece.global_position.distance_to(_fly_from[i])
		if piece.global_position.y > 2.55 and to_stack < from_start:
			return true
	return false


## True when a bursting steak is still leaving the corpse, clear of the hunter.
func burst_airborne() -> bool:
	if not _has_hunter:
		return false
	var high: int = 0
	for i: int in pieces.size():
		if _live[i] == 0 or _flying[i] == 1 or _bounces[i] > 0:
			continue
		if _age[i] < 0.12 or _age[i] > 0.32:
			continue
		var piece: Node3D = pieces[i]
		var gap: float = Vector2(piece.global_position.x - _hunter_at.x, piece.global_position.z - _hunter_at.z).length()
		var side: float = absf(piece.global_position.x - _hunter_at.x)
		if piece.global_position.y > 2.05 and gap > 0.85 and side > 0.55:
			high += 1
	return high >= 1


## True when bursting steaks have left the hunter, so the kill still shows the fountain.
func burst_clear() -> bool:
	if not _has_hunter:
		return false
	var seen: int = 0
	for i: int in pieces.size():
		if _live[i] == 0 or _flying[i] == 1:
			continue
		seen += 1
		var piece: Node3D = pieces[i]
		var gap: float = Vector2(piece.global_position.x - _hunter_at.x, piece.global_position.z - _hunter_at.z).length()
		if gap < 1.15:
			return false
	return seen > 0


func take_arrivals() -> int:
	var n: int = _arrivals
	_arrivals = 0
	return n


func begin_pickups(from: Vector3, room: int) -> int:
	var started: int = 0
	_hunter_at = from
	_has_hunter = true
	_room = room
	var magnet: float = float(Config.CARRY["magnet"])
	var magnet_sq: float = magnet * magnet
	var ready_after: float = float(Config.CARRY["collect_after"])
	for i: int in pieces.size():
		if started >= room:
			break
		if _live[i] == 0 or _flying[i] == 1:
			continue
		if _age[i] < ready_after or _bounces[i] == 0:
			continue
		var piece: Node3D = pieces[i]
		var dx: float = piece.global_position.x - from.x
		var dz: float = piece.global_position.z - from.z
		if dx * dx + dz * dz > magnet_sq:
			continue
		_flying[i] = 1
		_fly_t[i] = -_stagger
		_stagger = minf(_stagger + float(Config.CARRY["pickup_stagger"]), float(Config.CARRY["flight"]))
		_vel[i] = Vector3.ZERO
		_fly_from[i] = piece.global_position
		started += 1
	return started


func _burst(pos: Vector3, vel: Vector3, side: Vector3 = Vector3.ZERO) -> void:
	var i: int = _cursor
	_cursor = (_cursor + 1) % pieces.size()
	if _live[i] == 1:
		_hide(i)
	var piece: Node3D = pieces[i]
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	piece.scale = Vector3(meat_scale, meat_scale, meat_scale)
	_set_shown(piece, true)
	piece.global_position = Vector3(pos.x, pos.y, pos.z)
	piece.rotation = Vector3(float(Config.CARRY["rest_tilt"]), _rng.randf() * TAU, 0.0)
	_place_shadow(i, piece)
	_fly_from[i] = piece.global_position
	_burst_side[i] = side.normalized() if side.length_squared() > 0.01 else Vector3.ZERO
	_vel[i] = vel
	_age[i] = 0.0
	_bounces[i] = 0
	_live[i] = 1
	_flying[i] = 0
	Events.meat_spawned.emit(piece)


func _set_shown(piece: Node3D, shown: bool) -> void:
	piece.visible = shown
	var drawn: MeshInstance3D = piece as MeshInstance3D
	if drawn != null:
		# The software renderer kept drawing a hidden steak until the mesh was dropped.
		drawn.mesh = Steak.mesh() if shown else null
	if not shown:
		piece.position = Vector3(0.0, float(Config.CARRY["hide_y"]), 0.0)


func _make_shadow(i: int) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.bottom_radius = 0.28
	mesh.height = 0.02
	mesh.radial_segments = 10
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.24, 0.32, 0.38)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow_%d" % i
	shadow.mesh = mesh
	shadow.material_override = mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visible = false
	add_child(shadow)
	return shadow


func _place_shadow(i: int, piece: Node3D) -> void:
	var shadow: MeshInstance3D = _shadows[i]
	shadow.visible = true
	shadow.global_position = Vector3(piece.global_position.x, 0.03, piece.global_position.z)
	var lift: float = maxf(piece.global_position.y - float(Config.CARRY["rest_y"]), 0.0)
	var size: float = clampf(1.0 - lift * 0.18, 0.45, 1.0)
	shadow.scale = Vector3(size, 1.0, size)


func _hide(i: int) -> void:
	_live[i] = 0
	_flying[i] = 0
	_shadows[i].visible = false
	_set_shown(pieces[i], false)
	_vel[i] = Vector3.ZERO
	pieces[i].rotation.z = 0.0
	var meat_scale: float = float(Config.CARRY["piece_scale"])
	pieces[i].scale = Vector3(meat_scale, meat_scale, meat_scale)
