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
	"turn_speed": 5.0,
	"visual_scale": 1.42,
	"clip_blend": 0.08,           # s, crossfade between locomotion clips
	"run_clip_speed": 4.5,        # m/s at which the run clip plays at normal rate
}

## M0 — fixed tilted follow camera (src/ui/camera_rig.gd).
## Behind-above, looking down at the player; never rotated by the user.
## All values are M0 placeholders, framing is verified on a phone in portrait.
## Geometry is self-consistent: atan(height / distance_behind) ~= pitch_deg.
const CAMERA: Dictionary = {
	"distance_behind": 8.0,       # m, horizontal offset behind the player on +Z (forward is -Z)
	"height": 6.6,                # m, vertical offset above the player
	"pitch_deg": 36.0,            # degrees below the horizon (rig applies it as -X rotation)
	"follow_lerp_weight": 8.0,    # 1/s, exponential smoothing: 1.0 - exp(-weight * delta)
	"fov": 55.0,                  # degrees, horizontal because the rig keeps width (SPEC 7)
	"look_height": 1.05,          # m above the feet, so the hunt sits nearer the middle of the screen
	"look_lift": 4.55,            # m the look point rises with a full tower, so 50 and FULL stay on 16:9
	"stack_zoom": 0.15,           # SPEC 7: the rig glides out by up to 15% as the stack grows
	"arena_zoom": 1.30,           # framing scale in the giant's arena
	"hit_nudge": 0.05,            # m, camera kick when a bear is hit
	"zoom_from": 6,
	"zoom_full": 24,
}

## F1.3 / section 7 — map metres. North is -Z.
const MAP: Dictionary = {
	"camp_min_x": -6.0,
	"camp_max_x": 6.0,
	"camp_min_z": -5.0,
	"camp_max_z": 6.0,
	"gate_width": 4.0,
	"player_start": Vector3(0.0, 0.0, -4.4),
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
	"field_a_min_z": -25.6,
	"field_a_max_z": -11.6,
	"bear_look_range": 6.5,
	"pine_count": 72,
	"rock_count": 18,
	"fog_density": 0.006,
	"clearing_half_x": 10.5,      # no pines or rocks inside this strip north of camp
	"clearing_north": 12.0,       # m of open snow kept beyond the field's north edge
	"drift_count": 110,
	"pebble_count": 45,
	"tree_margin": 3.5,           # m beyond the clearing walls kept free of trunks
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
	"footprint_width": 0.22,
	"footprint_height": 0.04,
	"footprint_length": 0.36,
	"footprint_color": "#8fa4b8",
	"puff_count": 16,
	"puff_life": 0.35,
	"flake_count": 90,
	"flake_box": 8.0,
	"flake_height": 5.5,
	"flake_speed": 1.4,
	"move_threshold": 0.4,
	"flake_south": 5.0,           # m south of the hunter that flakes still cover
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
	"separation": 2.45,
	"player_gap": 2.05,           # m bears keep off the hunter, so the strike silhouette stays clear
	"spawn_gap": 1.9,
	"turn_speed": 3.2,
	"climb_seconds": 0.7,
	"sink_depth": 1.85,
	"min_living": 2,
	"min_living_grace": 1.2,
	"puff_life": 0.55,
	"puff_pool": 40,
	"hit_puff_scale": 0.38,
	"hit_puff_count": 3,
	"hit_puff_spread": 0.38,
	"hit_puff_height": 0.8,
	"hit_puff_pull": 0.7,
	"hit_puff_color": "#e8f3fb",
	"respawn_puff_scale": 1.0,
	"hit_freeze": 0.03,
	"hit_squash": 0.85,
	"hit_squash_time": 0.18,
	"hit_push": 0.1,
	"flash_time": 0.28,
	"flash_alpha": 0.14,
	"flash_emit": 0.06,
	"death_sink": 0.8,
	"death_freeze": 0.06,
	"prime_chance": 0.06,
	"golden_chance": 0.005,
	"golden_pity": 150,
	"fight_range": 2.55,
	"flank_deg": 35.0,
	"fight_turn": 7.0,
	"approach_speed": 3.2,
	"approach_stop": 2.05,
	"pair_spread": 1.95,
	"wander_min": 2.5,
	"wander_max": 5.0,
	"flinch_time": 0.34,
	"recoil": 0.4,
	"recoil_time": 0.3,
	"clip_blend": 0.1,
	"death_pop": 0.10,
	"death_pop_time": 0.2,
	"death_sink_from": 0.22,
	"puff_speed": 3.2,
	"death_puff_count": 8,
	"death_puff_scale": 0.55,
	"death_puff_speed": 4.0,
	"wander_reach": 3.5,
	"rest_min": 0.8,
	"rest_max": 2.5,
	"home_bias": 0.55,            # pull of wander targets toward the middle of the field
	"death_knock": 1.70,
	"body_scale": 0.96,
	"depth_weight": 1.0,
	"group_size": 3,
	"shove_speed": 6.0,           # m/s a bear gives way when the hunter walks into it
	"edge_give": 0.35,            # m beyond the field a bear may be pushed
	"walk_clip_speed": 1.0,
}

## M1 — proximity scan, swing cadence, AOE resolve. SPEC 8.3.
const COMBAT: Dictionary = {
	"swing_interval": 0.50,
	"damage_at": 0.18,
	"start_range": 2.08,
	"hit_radius": 2.20,
	"hit_arc_deg": 200.0,
	"face_speed": 18.0,           # rad/s, yaw toward the bear while a swing is live
	"rest_when_full": true,       # no new swings while the stack is full
	"lock_slack": 0.8,            # extra reach on the bear the swing was aimed at
	"flank_side": 1.15,           # m sideways before a swing, so the spear crosses the bear in view
	"flank_depth": 1.05,          # m along the camera axis allowed while the hunter stands beside
	"flank_wait": 1.40,           # s to reach the bear's side before a front swing is allowed
}

## F3.5 — hit sparks, slash arc and health pips (src/ui/feedback.gd).
const FEEDBACK: Dictionary = {
	"slash_from": 0.09,
	"slash_time": 0.25,
	"slash_inner": 1.35,
	"slash_outer": 2.15,
	"slash_span_deg": 90.0,
	"slash_sweep_deg": 80.0,
	"slash_height": 1.05,
	"slash_color": "#f4fbff",
	"spark_pool": 60,
	"spark_hit": 8,
	"spark_death": 10,
	"spark_life": 0.34,
	"spark_speed": 6.5,
	"spark_size": 0.22,
	"spark_height": 1.1,
	"spark_pull": 0.15,
	"spark_color": "#ffb02e",
	"pip_height": 1.55,
	"pip_size": 0.14,
	"pip_gap": 0.20,
	"pip_on": "#ff5a4a",
	"pip_off": "#3a4654",
	"ring_time": 0.35,
	"ring_radius": 0.55,
	"ring_pool": 4,
	"slash_alpha": 0.78,
	"ring_color": "#c5d7e6",
	"slash_start_deg": 100.0,
	"slash_follow": 0.08,         # s the spear takes from contact to the end of the sweep
	"slash_ahead": 1.85,          # m in front of the hunter the crescent sits, onto the bear
	"slash_contact_deg": -50.0,   # spear yaw at contact, from make_hunter.py
}

## M2/M3 — carried count, capacity, deposit.
## start_capacity is fixed by docs/01-game-design.md ("Start at 5") and by the
## save model default in docs/02-architecture.md. GameState reads it as its default.
const CARRY: Dictionary = {
	"start_capacity": 5,
	"magnet": 1.6,
	"collect_after": 0.35,
	"flight": 0.22,
	"lifetime": 60.0,
	"loose_limit": 120,
	"pop_up_min": 3.2,
	"pop_up_max": 4.0,
	"pop_side_min": 1.2,
	"pop_side_max": 1.8,
	"gravity": 30.0,
	"piece_scale": 1.0,
	"spawn_y": 0.9,
	"rest_y": 0.33,               # m centre of a tilted steak, so the rim stays above the snow
	"bounce": 0.4,
	"slide": 0.12,
	"spin": 9.0,
	"fade_time": 0.6,
	"flight_arc": 1.7,
	"tag_height": 2.15,
	"tag_bob": 0.08,
	"tag_bob_speed": 3.4,
	"tag_font": 56,
	"tag_outline": 20,
	"tag_pixel": 0.009,
	"stack_drawn": 20,
	"stack_piece_h": 0.52,
	"stack_back": 0.568,
	"stack_base": 1.846,
	"stack_spring": 38.0,
	"stack_damp": 2.3,
	"stack_lean": 0.11,
	"stack_squash": 0.82,
	"stack_squash_time": 0.12,
	"stack_yaw": 0.72,
	"stack_scale": 1.02,
	"stack_tall_max": 1.45,
	"fan_deg": 40.0,
	"burst_pop_time": 0.12,
	"tumble": 0.6,
	"pickup_stagger": 0.07,
	"tag_gap": 0.42,
	"tag_color": "#fff3d6",
	"tag_full_color": "#ffc93c",
	"tag_outline_color": "#1b2430",
	"stack_max_lean": 1.05,
	"stack_tall_from": 20,        # above this the tower grows toward stack_tall_max at 50
	"tag_fall": 3.0,              # 1/s, how quickly the tag follows a shrinking tower
	"land_near": 1.15,            # m from the corpse when no hunter is close
	"foot_clear": 2.20,           # m a full pack keeps a leftover steak off the boots
	"meat_glow": 0.22,            # self-light on the red cut only, so the pale rim stays below white
	"stack_chunky": 6,            # pieces kept at full thickness
	"stack_thin": 0.62,           # thickness share of the pieces above them
	"stack_wide_max": 1.25,       # extra width of a 50-piece tower
	"land_side": 0.40,            # m to each side of a far corpse
	"land_beside": 1.18,          # m beside the hunter, off the corpse and inside the magnet
	"burst_off": 1.55,            # m the fountain starts beside the hunter, clear of the hood
	"burst_bow": 0.7,             # m/s the fountain bows sideways, off the hunter's hood
	"burst_cam": 0.58,            # m toward the camera, so the fountain stays in front of the hunter
	"hide_y": -40.0,              # m parked below the snow when a pooled steak is hidden
	"tag_side": 0.38,             # m beside the tower so the tag belongs to the hunter
	"fly_scale": 1.05,            # flying steaks stay readable without covering the hunter
	"stack_side": 0.12,           # m beside the hunter, so the tower stays on the pack
	"rest_tilt": -0.46,           # rad a steak leans, so the cut and the thick rim both show
	"seek_meat": 48.0,            # m the bot walks to leftover steaks after a pour
	"collect_hold": 1.7,          # m, no new swing while settled meat this close can still fit
	"flight_side": 1.25,          # m the pickup arc bows away from the hunter
	"stack_tilt": -0.22,          # rad each stacked steak leans, so the pile shows thickness
	"stack_piece_lag": 0.28,      # higher pieces use a softer spring, so the tower curves
	"bear_clear": 2.15,           # m a steak stays off a bear, past the head and the body
	"path_clear": 14.0,           # m a leftover sits north of the field edge once the hunter walks home
	"path_side": 7.2,             # m a leftover sits off the centre path once the hunter walks home
}

## M4 — raw -> cooked timers, rack stock.
const COOKING: Dictionary = {
	"raw_limit": 40,
	"deposit_slow": 0.08,
	"deposit_fast": 0.02,
	"deposit_flight": 0.36,
	"deposit_arc": 0.22,          # m the pour rises. More height projects onto the path
	"deposit_floor": 0.85,        # m a poured steak stays above the snow
	"deposit_bow": 0.12,          # m the pour bows toward the fire
	"deposit_front": 0.02,        # m the pour bows toward the camera, without circling the hunter
	"deposit_pool": 16,
	"rack_shown": 40,
	"rack_piece_scale": 0.58,
	"rack_offset_x": -1.30,
	"rack_y": 0.46,
	"rack_z": -0.20,
	"rack_cols": 3,
	"rack_col_gap": 0.38,
	"pour_y": 0.9,
	"standin_keep": 8,            # raw pieces that stay on the tray between trips
	"standin_cook": 3.0,          # s per extra raw piece until F4.1 cooking
	"flame_y": 0.72,
	"flame_height": 0.52,
	"flame_radius": 0.08,
	"flame_flicker": 0.14,
	"flame_speed": 11.0,
	"flare_time": 0.35,
	"flare_grow": 0.6,
	"flame_outer": "#ff7a1f",
	"flame_inner": "#ffd04a",
	"deposit_total": 0.8,         # s a full stack takes to pour, within the slow and fast limits
	"hop_time": 0.25,
	"hop_height": 0.8,
	"rack_gap": 0.22,             # m between raw pieces on the tray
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
