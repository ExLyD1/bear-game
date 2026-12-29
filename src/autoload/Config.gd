extends Node
## Config — the single source of every tunable number in Bear Camp.
##
## Autoload name: Config (registered by the human in Project Settings -> Autoload).
## Constants only. No logic, no state, no node access.
##
## One const Dictionary per system, in the order the systems appear in the game loop.
## Sections belonging to later milestones exist but are empty; they are filled in
## by the milestone that owns them. Do not read a key that is not declared here.


## M0 — player controller (scenes/player/player.gd).
## walk_speed is fixed by the save model in docs/02-architecture.md.
## acceleration / deceleration / turn_speed are M0 placeholders (arcade-idle feel),
## to be re-tuned by loop-auditor once the round trip is measurable.
const PLAYER: Dictionary = {
	"walk_speed": 4.5,            # m/s, top ground speed
	"acceleration": 40.0,         # m/s^2 toward the joystick vector (~0.11 s to top speed)
	"deceleration": 55.0,         # m/s^2 when the joystick is released (snappier than accel)
	"turn_speed": 14.0,           # rad/s, yaw rotation toward the movement direction
	"visual_scale": 1.82,         # hunter mesh scale so the blue coat wins the portrait frame
}

## M0 — fixed tilted follow camera (src/ui/camera_rig.gd).
## Behind-above, looking down at the player; never rotated by the user.
## All values are M0 placeholders, framing is verified on a phone in portrait.
## Geometry is self-consistent: atan(height / distance_behind) ~= pitch_deg.
const CAMERA: Dictionary = {
	"distance_behind": 7.0,       # m, horizontal offset behind the player on +Z (forward is -Z)
	"height": 8.5,                # m, vertical offset above the player
	"pitch_deg": 50.0,            # degrees below the horizon (rig applies it as -X rotation)
	"follow_lerp_weight": 8.0,    # 1/s, exponential smoothing: 1.0 - exp(-weight * delta)
	"fov": 55.0,                  # degrees, horizontal because the rig keeps width (SPEC 7)
	"look_height": 1.1,           # m above the feet, so the body sits nearer the middle of the screen
	"stack_zoom": 0.28,           # extra pull-back at a full stack
	"arena_zoom": 1.30,           # framing scale in the giant's arena
	"hit_nudge": 0.05,            # m, camera kick when a bear is hit
}

## F1.3 / section 7 — map metres. North is -Z.
const MAP: Dictionary = {
	"camp_min_x": -6.0,
	"camp_max_x": 6.0,
	"camp_min_z": -5.0,
	"camp_max_z": 6.0,
	"gate_width": 4.0,
	"player_start": Vector3(0.0, 0.0, -3.0),
	"drop_zone": Vector3(0.0, 0.0, 0.0),
	"drop_radius": 1.5,
	"fire_1": Vector3(-2.0, 0.0, -2.2),
	"ground_size": 120.0,
	"fence_post_spacing": 1.5,
	"fence_height": 1.35,
	"border_inner": 13.5,
	"border_outer": 34.0,
	"hill_radius": 52.0,
	"wall_inset": 16.0,
	"field_a_min_x": -8.0,
	"field_a_max_x": 8.0,
	"field_a_min_z": -24.0,
	"field_a_max_z": -15.0,
	"bear_look_range": 14.0,
	"pine_count": 72,
	"rock_count": 18,
	"fog_density": 0.006,
}

## F1.1 — floating joystick. Sizes are in the 1080-wide layout (SPEC.md 11).
const UI: Dictionary = {
	"joystick_base_px": 260.0,
	"joystick_knob_px": 120.0,
	"joystick_opacity": 0.35,
	"joystick_full_throw": 0.70,  # full speed at 70% of the throw
	"joystick_zone_top": 0.40,    # lower 60% of the screen
}

## F1.6 — footprints, running puffs and falling snow. Counts are pool sizes.
const SNOW: Dictionary = {
	"footprint_count": 48,
	"footprint_life": 2.6,
	"footprint_spacing": 0.55,
	"footprint_width": 0.24,
	"footprint_height": 0.04,
	"footprint_length": 0.44,
	"footprint_color": "#4e6578",
	"puff_count": 16,
	"puff_life": 0.45,
	"flake_count": 90,
	"flake_box": 7.0,
	"flake_height": 5.5,
	"flake_speed": 1.4,
	"move_threshold": 0.4,
}

## F2.1 / SPEC 8. Levels stay equal to tools/econ_sim.py. A test checks that.
const LEVELS: Dictionary = {
	"capacity": [5, 8, 12, 18, 26, 36, 50],
	"damage": [1, 2, 3, 5, 8],
	"speed": [4.5, 5.2, 5.9, 6.6],
	"price": [5, 8, 12, 18, 27, 40],
	"cook_seconds": [1.2, 0.8, 0.5],
}

## M1 — bear field: pooling, wander, HP, death, respawn. SPEC 6.4 and 8.3.
const BEARS: Dictionary = {
	"field_a_count": 6,
	"field_b_count": 6,
	"field_c_count": 1,
	"polar_hp": 3,
	"polar_meat": 2,
	"scarred_hp": 8,
	"scarred_meat": 5,
	"giant_hp": 60,
	"giant_meat": 40,
	"wander_speed": 0.8,
	"respawn_min": 6.0,
	"respawn_max": 8.0,
	"giant_respawn": 25.0,
	"separation": 2.8,
	"player_gap": 2.72,
	"spawn_gap": 2.4,
	"turn_speed": 3.2,
	"climb_seconds": 0.7,
	"sink_depth": 1.15,
	"min_living": 2,
	"min_living_grace": 3.0,
	"puff_life": 0.55,
	"puff_pool": 18,
	"hit_puff_scale": 0.69,
	"hit_puff_count": 3,
	"hit_puff_spread": 0.38,
	"hit_puff_height": 0.64,
	"hit_puff_pull": 0.86,
	"hit_puff_color": "#e8f3fb",
	"respawn_puff_scale": 1.0,
	"hit_freeze": 0.03,
	"hit_squash": 0.85,
	"hit_squash_time": 0.18,
	"hit_push": 0.08,
	"flash_time": 0.22,
	"flash_alpha": 0.40,
	"flash_emit": 0.80,
	"death_sink": 0.8,
	"death_freeze": 0.06,
	"prime_chance": 0.06,
	"golden_chance": 0.005,
	"golden_pity": 150,
}

## M1 — proximity scan, swing cadence, AOE resolve. SPEC 8.3.
const COMBAT: Dictionary = {
	"swing_interval": 0.5,
	"damage_at": 0.22,
	"start_range": 3.05,
	"hit_radius": 2.82,
	"hit_arc_deg": 200.0,
	"face_speed": 18.0,           # rad/s, yaw toward the bear while a swing is live
}

## M2/M3 — carried count, capacity, deposit.
## start_capacity is fixed by docs/01-game-design.md ("Start at 5") and by the
## save model default in docs/02-architecture.md. GameState reads it as its default.
const CARRY: Dictionary = {
	"start_capacity": 5,
	"magnet": 1.6,
	"collect_after": 0.35,
	"flight": 0.38,
	"lifetime": 60.0,
	"loose_limit": 120,
	"pop_up_min": 9.6,
	"pop_up_max": 11.4,
	"pop_side_min": 2.2,
	"pop_side_max": 3.1,
	"gravity": 16.0,
	"piece_scale": 1.95,
	"spawn_y": 0.4,
	"rest_y": 0.06,
	"bounce": 0.38,
	"slide": 0.55,
	"spin": 1.4,
	"fade_time": 0.6,
	"flight_arc": 1.25,
	"back_height": 1.35,
	"tag_height": 3.55,
	"tag_bob": 0.12,
	"tag_bob_speed": 3.4,
	"tag_font": 46,
	"tag_outline": 10,
	"tag_pixel": 0.0075,
	"stack_drawn": 20,
	"stack_piece_h": 0.28,
	"stack_back": 0.92,
	"stack_base": 3.02,
	"stack_spring": 11.0,
	"stack_damp": 5.5,
	"stack_lean": 0.32,
	"stack_squash": 0.82,
	"stack_squash_time": 0.12,
	"stack_yaw": 0.4,
	"stack_scale": 1.55,
	"stack_tall_max": 1.12,
}

## M4 — raw -> cooked timers, rack stock.
const COOKING: Dictionary = {
	"raw_limit": 40,
	"deposit_slow": 0.08,
	"deposit_fast": 0.02,
	"deposit_flight": 0.42,
	"deposit_arc": 1.45,
	"deposit_pool": 8,
	"rack_shown": 8,
	"rack_piece_scale": 1.18,
	"rack_offset_x": 1.28,
}

## M4 — spawn cadence, queue slots, purchase, payout.
const CUSTOMERS: Dictionary = {
	"spawn_interval": 1.6,
	"serve_time": 1.6,
	"walk_speed": 2.2,
	"order_min": 1,
	"order_max": 3,
	"queue_limit": 5,
}

## M7 — hauler / hunter state machines.
const WORKERS: Dictionary = {
	"walk_speed": 3.0,
	"boots_bonus": 0.25,
	"hauler_carry": 6,
	"hunter_swing": 1.25,
}

## M5 — buy pad ids, costs, drain rate, prerequisites. Order matches econ_sim.py.
const PADS: Dictionary = {
	"dwell": 0.25,
	"dwell_speed": 0.4,
	"fill_time": 1.2,
	"fill_max": 1.5,
	"visible_limit": 3,
	"order": [
		"cap_1", "spear_1", "cap_2", "speed_1", "fire_2", "price_1", "fence_1", "cap_3",
		"hauler_1", "hunter_1", "spear_2", "counter_2", "price_2", "cook_1", "cap_4", "speed_2",
		"cashier", "hunter_2", "hauler_2", "price_3", "fire_3", "spear_3", "cap_5", "fence_2",
		"counter_3", "cook_2", "price_4", "speed_3", "hunter_3", "hauler_3", "cap_6", "spear_4",
		"price_5", "lodge",
	],
	"cost": {
		"cap_1": 19, "spear_1": 46, "cap_2": 68, "speed_1": 98, "fire_2": 130, "price_1": 150,
		"fence_1": 300, "cap_3": 300, "hauler_1": 430, "hunter_1": 460, "spear_2": 800,
		"counter_2": 850, "price_2": 950, "cook_1": 1400, "cap_4": 1500, "speed_2": 1800,
		"cashier": 2000, "hunter_2": 2300, "hauler_2": 2300, "price_3": 3500, "fire_3": 5300,
		"spear_3": 5700, "cap_5": 5800, "fence_2": 6800, "counter_3": 6300, "cook_2": 7700,
		"price_4": 8200, "speed_3": 12000, "hunter_3": 15000, "hauler_3": 15000, "cap_6": 19000,
		"spear_4": 20000, "price_5": 22000, "lodge": 45000,
	},
	"needs": {
		"cap_2": ["cap_1"], "cap_3": ["cap_2"], "hauler_1": ["fence_1"], "hunter_1": ["hauler_1"],
		"spear_2": ["spear_1"], "price_2": ["price_1"], "cap_4": ["cap_3"], "speed_2": ["speed_1"],
		"cashier": ["counter_2", "fence_1"], "hunter_2": ["hunter_1"], "hauler_2": ["hauler_1"],
		"price_3": ["price_2"], "fire_3": ["fence_1"], "spear_3": ["spear_2"], "cap_5": ["cap_4"],
		"fence_2": ["fence_1"], "counter_3": ["counter_2"], "cook_2": ["cook_1"], "price_4": ["price_3"],
		"speed_3": ["speed_2"], "hunter_3": ["hunter_2", "fence_2"], "hauler_3": ["hauler_2", "fence_2"],
		"cap_6": ["cap_5"], "spear_4": ["spear_3"], "price_5": ["price_4"],
		"lodge": ["fence_2"],
	},
	"valley_income": 1.5,
	"valley_price": 1.35,
}

## M6 — save schema. Only the schema version exists at M0; autosave interval,
## offline-earnings window and rate land with SaveManager in M6.
const SAVE: Dictionary = {
	"version": 1,
}
