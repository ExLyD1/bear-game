# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `27aefdc` (`wip(core): flash the hit and keep the pickup near the hunter [F3.5]`) on branch `cursor/bear-camp-complete-ea8f`. Scope: 60 seconds of hunting and carrying. World, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and the stand-in fire. Cooking, customers, cash, pads, workers, the green guide arrow and the pulsing joystick hand are later features and were left out. Sound was not judged. There is no phone.

Hunting and carrying are dull to watch. A stranger watching 60 seconds sees a hunter who holds a walking stick, a strike whose blade sits in empty snow, a first-hit still of a cream bear, two pink steaks parked beside the hood, a pickup slab hanging off the hunter, a candy-cane tower, and a pour that leaves steaks on the snow beside a cone fire. The loop starts: first kill at 4.13 s, first FULL at 11.25 s, first deposit at 16.28 s. The minute then spends 33.92 s inside the field, 10.90 s walking out, 11.03 s walking home, and 1.10 s in the drop zone. The beats that should be fun to watch fail to read from the game camera. Doubt is enough. This core fails the kill point in SPEC 17.

## What I reviewed and the evidence

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400). The 2400 stills show the same hunt, stack, pour and fire as the 1920 stills, with more sky and dirt. I read `reports/shots/stats.json` and `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `src/ui/feedback.gd`, `tools/blender/make_hunter.py`, `tools/shots/take_shots.gd` and `DECISIONS.md`.

Commands I ran myself:

- `godot --headless --path /workspace --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

bot start mode=smoke seed=1 minutes=3.00
bot wrote res://reports/bot/smoke.json
```

The file reports `first_kill_s` 4.13333333333332, `trip_median_s` 16.266666666667, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180.000000000035, `node_count` 587, `slowest_frame_ms` 16.6666666666667.

- Extra probe under `reports/` only: `godot --headless --path /workspace --fixed-fps 60 -s reports/probe/core_60s.gd`, a 60 s headless loop driven like the smoke bot. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

probe start
probe wrote res://reports/probe/core_60s.json
kills=10 first_kill=4.13 first_full=11.25 first_deposit=16.28 swings=27 deposits=15
walk_out=10.90 hunt=33.92 walk_home=11.03 deposit=1.10 other=3.07
max_loose=3 leftover_home_max=2 leftover_end=2 kill_z_median=-20.58 carried_end=3 trips=3 trip_median=16.98
```

Visual claims use the official stills. The 60-second timing uses the headless probe and the smoke bot. `stats.json` reports `dark` 0.0 on every picture and `clipped` at most 3e-05. Distinct colours after the 4-bit reduction sit between 88 and 298.

## SPEC 17: a hard look at 60 seconds

SPEC 17 says to look hard at 60 seconds of play before building the economy, and that nothing later repairs a dull core. In those 60 seconds the hunter walked out for 10.90 s, hunted for 33.92 s, walked home for 11.03 s, stood in the drop zone for 1.10 s, and spent 3.07 s on other movement. Hunting is more than half the minute. That hunt is 27 swings and 10 kills. Polar bears have 3 health, so 10 kills need 30 hits. The hunter stands among the pack, waits for meat, and swings again. The interesting beats (burst, pickup, stack, pour) are short, and the stills that were taken to show them miss.

`first_second_1080x1920.png` and `first_second_1080x2400.png` put the hunter at the gate with the spear as a walking stick. Six cream bears sit in the field. SPEC 6.3 wants three bears in view and first swings at 5 s. The first kill is at 4.13 s. SPEC 6.3 also wants the stack at 5 by 12 s and the pour at 20 s. The probe hit FULL at 11.25 s and the first deposit at 16.28 s. The clock is close. The pictures of those beats fail.

The smoke trip median is 16.27 s. SPEC 6.2 asks for 15 to 30 s for the whole game, including cash. The 60 s probe trip median is 16.98 s. Length sits inside the band. The failure is that watching the hunt and the carry is dull.

Hunting and carrying are dull. The kill, the pickup, the stack and the pour fail to carry a minute that is mostly standing in a pack and waving a stick.

## Ten worst problems

### 1. The official strike still points the spear into empty snow

What: The strike that SPEC 12.2 says is seen ten thousand times fails to read as a blade landing on a bear. The official mid-swing still shows a brown pole pointing left, with the grey blade tip in empty snow.

Where: `mid_swing_1080x1920.png`; `mid_swing_1080x2400.png`; `hunter_swing_1080x1920_sheet.png`; `hunter_swing_1080x2400_sheet.png`; `tools/shots/take_shots.gd`; `tools/blender/make_hunter.py` KEYS; `src/systems/player_combat.gd`; `Config.COMBAT`.

What I saw: `take_shots.gd` waits `damage_at` plus 3 frames after the first swing, then saves `mid_swing`. Damage lands at 0.18 s, so this still is after contact. In `mid_swing_1080x1920.png` the hunter faces camera-left. A cream bear stands immediately in front of the hunter, and the two bodies share one silhouette. The spear is a brown pole running left of the hunter. The blade tip sits in empty snow. The steel blade fails to read as a point on the animal. `hunter_swing_1080x1920_sheet.png` is twelve frames of a later swing with `2/5` already on the tag. Some frames put the pole near a bear. Several frames point it at empty snow or across the hunter's coat. `make_hunter.py` KEYS put contact at clip time 0.29 with spear yaw -62 and pitch 22, and the comment says "blade on the bear". `Config.COMBAT` uses `swing_interval` 0.62, `start_range` 2.70 and `hit_radius` 3.30. SPEC 8.3 asks for 0.5 s, 2.4 m and 2.2 m. Damage still applies. The picture of the strike fails to show a strike.

Why a player would care: Automatic swings are the whole fight. If the blade sits in empty snow, the player has no picture of why the animal reacted. A player watching the hunt sees a hunter waving a stick beside animals that flinch for no visible reason.

### 2. The official hit still shows a cream bear, with no flash and no sparks

What: SPEC 6.4 and SPEC 14 ask each hit for a white flash, squash, push and snow burst. The still taken one frame after the first hit shows the same cream bear as the strike still. Orange sparks are absent.

Where: `bear_hit_1080x1920.png`; `bear_hit_1080x2400.png`; `src/systems/bear.gd` `take_hit`; `Config.BEARS["flash_alpha"]`, `flash_time`, `flash_emit`; `src/ui/feedback.gd`; `tools/shots/take_shots.gd`.

What I saw: `take_shots.gd` waits 1 frame after the first hit, then saves `bear_hit`. `Config.BEARS["flash_time"]` is 0.28 s, so the flash should still be on. In `bear_hit_1080x1920.png` the bear under the pole is cream, the same as in `mid_swing_1080x1920.png`. A pixel compare of those two 1080x1920 stills finds 4.86 percent of pixels changed by more than 12 on the summed RGB channels. Near-white pixel counts (every channel at least 240) are 1165 on the strike still and 1090 on the hit still. Orange spark pixels on both stills are 0. The hunter still covers the bear. The spear still points left. `hunter_swing_1080x1920_sheet.png` does show a white bear on some later frames, with orange squares. The official still named for the first hit fails to show that flash. `feedback.gd` `_draw_pips` fills the pip buffer with zeros. The fight has no bar and no readable flash on the still that is supposed to prove the hit.

Why a player would care: Hitting bears has to feel good before the economy exists. If the hit still looks like a hunter standing on an unchanged bear, the three hits that fill a polar kill have no picture. The player is left with a pole that misses and a bear that stays cream.

### 3. The burst still parks two steaks beside the hood, and the death still leaves meat on a full-size corpse

What: Polar bears drop two pieces. SPEC 6.4 asks for meat that flies out in an arc, a pop, and a body that sinks into the snow within 0.8 s. The burst still shows two steaks sitting beside the hunter. The death still shows a full-size bear lying in the snow with a steak on its back.

Where: `meat_drop_1080x1920.png`; `meat_drop_1080x2400.png`; `bear_death_1080x1920.png`; `bear_death_1080x2400.png`; `bear_death_1080x1920_sheet.png`; `src/systems/meat_pool.gd` `_on_bear_died`; `src/systems/bear.gd` `_step_death`; `Config.CARRY`; `Config.BEARS["death_sink"]`.

What I saw: `take_shots.gd` waits 10 frames after the first kill, then waits until `burst_clear()` or 28 more frames, then saves `meat_drop`. In `meat_drop_1080x1920.png` one pink steak sits left of the spear and one sits right of the hunter's shoulder. Orange sparks and white puffs sit in the gap. The dying bear is a pale lump behind the hunter. There is no fountain a stranger can read as meat leaving a body. `Config.CARRY["burst_off"]` is 2.35 m, so the pieces start 2.35 m off the corpse. `land_beside` is 1.48 m. The code aims the drop beside the hunter. The still shows steaks parked at the hood. `bear_death_1080x1920.png`, 36 frames after the drop still, shows a cream bear still full size in the foreground, lying on its side, with a pink steak sitting on its head and back. A second steak sits on the snow to the right. The death sheet is 12 frames over 1 s from the kill. Frame 2 shows a white bear, orange sparks and steaks in the air. The last frames still show a lying bear. SPEC 6.4 asks the body to sink within 0.8 s. `_step_death` starts the sink at `death_sink_from` 0.62 of 0.8 s. The still taken for death still shows the body.

Why a player would care: The burst is the reward for the kill. Two steaks sitting beside the hood look like props placed after the fact. A player cannot see meat leave the body. The death that should burst and sink looks like a bear lying in the snow while a steak rests on its back.

### 4. The pickup still hangs a steak in the air, with no stack in view

What: SPEC 6.5 and SPEC 14 ask meat within 1.6 m to fly to the player and land on the stack. The still taken for that beat shows one steak in the air as a thick pink slab, a second steak on the snow, and an empty back.

Where: `meat_pickup_1080x1920.png`; `meat_pickup_1080x2400.png`; `src/systems/meat_pool.gd` flight path and `readable_flight()`; `Config.CARRY["flight"]`, `flight_arc`, `flight_side`, `fly_scale`, `rest_tilt`.

What I saw: `take_shots.gd` waits until `readable_flight()` is true, then saves `meat_pickup`. `readable_flight()` asks for a flying steak with `u` between 0.58 and 0.86, `y` above 2.55 m, and closer to the stack than to the start. In `meat_pickup_1080x1920.png` the hunter faces camera-right. The spear is a horizontal brown bar. One pink steak hangs in the air to the left of the hunter, tilted so the cut faces the camera. A second pink steak sits on the snow to the right. The stack is absent from the picture. A cream bear fills the lower-left foreground and covers the hunter's left side. SPEC 8.3 asks for a 0.22 s flight. `Config.CARRY["flight"]` is 0.62. `flight_arc` is 1.7 and `flight_side` is 1.25. `rest_tilt` is -1.05, so the cut faces the camera as a slab. The piece sits nearer the hunter than a lid in the trees. It still fails to read as meat landing on a tower.

Why a player would care: The flight is the beat between the kill and the pack filling. If the piece reads as a slab hanging beside a hunter with an empty back, the player cannot see the stack grow. The hunt becomes a series of pink stickers, one in the air and one left on the snow.

### 5. The minute is 34 seconds of a stuttering hunt

What: More than half of the first 60 seconds is spent inside Field A. The hunter walks in, waits, swings, waits for meat, and swings again. The fight fails to flow.

Where: 60 s probe; `src/systems/player_combat.gd` `_meat_waiting`, `_pack_still_closing`, `_meat_budget`; `Config.CARRY["collect_hold"]`, `flight`; `Config.COMBAT["swing_interval"]`; `Config.BEARS["polar_hp"]`; `hunter_walk_1080x1920_sheet.png`; `bear_field_1080x1920.png`.

What I saw: The probe reports `hunt=33.92`, `swings=27`, `kills=10`. Ten polar bears at 3 health need 30 hits. `player_combat.gd` holds the next swing while any steak is flying, and while settled meat within `collect_hold` 4.0 m can still fit. Flight lasts 0.62 s. The first swing also waits up to 0.70 s for a closing pack. `_meat_budget` leaves a bear standing when a kill would spill more than one steak. `hunter_walk_1080x1920_sheet.png` is twelve frames of the hunter walking a pale path toward small bears, spear held as a stick, pose barely changing. `bear_field_1080x1920.png` is the same path from closer: a large hunter, a long strip of snow, and bears that still sit as distant lumps. Median kill z in the probe was -20.58. Field A in `Config.MAP` runs from z -16 to z -32.

Why a player would care: SPEC 6.1 says movement is the only verb. A hunt that spends most of the minute standing in a pack, holding the spear while steaks settle, feels like waiting. Watching 34 seconds of that stutter is dull. Later cash and pads cannot make the swing land or the wait disappear.

### 6. The stack is a candy-cane of pink-and-white bands

What: The tower on the back is the star of the game. In the stills it is a column of overlapping pink-and-white bands. At 18 and 50 pieces the tower is the first thing the eye finds. The hunter is a blue figure at the base.

Where: `stack_5_1080x1920.png`; `stack_18_1080x1920.png`; `stack_50_1080x1920.png`; `full_tag_1080x1920.png`; `stack_sway_1080x1920_sheet.png`; `stack_sway_50_1080x1920_sheet.png`; `src/systems/carry.gd`; `Config.CARRY["stack_scale"]`, `stack_piece_h`, `stack_tilt`, `stack_side`; `Config.CAMERA["stack_zoom"]`.

What I saw: `stack_5_1080x1920.png` shows five thick steaks with pale rims, packed into a leaning candy cane beside the hunter's hood, with FULL above and a leftover steak on the snow. `full_tag_1080x1920.png` shows the same spiral from the front, FULL to the right, and a leftover disc at the hunter's feet. `stack_18_1080x1920.png` and `stack_50_1080x1920.png` show the same spiral, taller. At 50 the FULL tag sits at the top of the portrait and the tower fills the frame from the hunter to the sky. The hunter is still on screen. The tower is what the eye finds first. SPEC 12.1 says the player must be the first thing the eye finds in every screenshot. The sway sheets show the tower leaning as the hunter runs. Individual pieces fail to read as a spring of separate steaks; the spiral tips as one candy cane. `carry.gd` draws stack pieces at `stack_scale` 1.28, offsets the tower `stack_side` 0.72 m, leans each piece `stack_tilt` -0.48 rad, and springs each piece with `stack_piece_lag` 0.28. `stack_zoom` is 0.15. The pieces still merge into stripes.

Why a player would care: SPEC 6.5 says the stack is the star, one column, a slight random turn per piece, swaying like a spring. A player who sees a candy cane cannot see steaks pile up. A 50-piece tower that owns the frame hides the body the player is moving. The walk home is 11 seconds of the minute. The only thing to watch on that walk is the tower.

### 7. The pour leaves steaks on the snow, and leftover steaks stay on the path

What: Standing in the drop zone should pour the stack one piece at a time, speeding up, with pieces arcing into the fire. The 60 s probe spent 1.10 s depositing. The stills show steaks sitting on the snow, a spear laid through the flame, and leftover steaks on the path.

Where: `deposit_5_1080x1920.png`; `deposit_5_1080x2400.png`; `deposit_1080x1920.png`; `deposit_1080x2400.png`; `src/systems/deposit.gd`; `Config.COOKING`; 60 s probe.

What I saw: The probe reports `deposit=1.10`, `deposits=15`, `leftover_home_max=2`, `leftover_end=2`, `max_loose=3`. `deposit_5_1080x1920.png` shows the hunter in the beige ring, tag `2/5`, a two-piece stack, the spear held as a horizontal bar through the orange cone, one steak on the wooden tray, and three pink steaks sitting on the snow path north of the gate. `deposit_1080x1920.png` is a staged 18-capacity pour: tag `9/18`, a tall tower still on the back, steaks in an arc, and more steaks sitting on the snow and on the tray. The spear again crosses the flame. SPEC 6.6 asks the pour to speed up from 0.08 s to 0.02 s per piece, with pieces arcing into the fire. `Config.COOKING["deposit_total"]` is 0.8 s for a full stack. `deposit.gd` clamps the wait between `deposit_fast` 0.02 and `deposit_slow` 0.08. SPEC 6.5 lets leftover meat stay 60 s. The picture of coming home is a littered path and a short dump beside a cone.

Why a player would care: Coming home with a full pack is the payoff of the hunt. A one-second dump, with steaks still lying on the path behind and more steaks sitting on the snow beside the fire, feels like dropping inventory into a bin and leaving the mess. The player gets no show of meat going into a fire.

### 8. The stand-in fire is orange cones on a tray of discs

What: The drop zone payoff is a wooden tray beside unshaded cones. Poured meat reads as pink lids on a plank. The fire fails to look like a place meat cooks.

Where: `deposit_5_1080x1920.png`; `deposit_1080x1920.png`; `first_second_1080x1920.png`; `src/systems/fire.gd` `_build_flames`; `Config.COOKING`; `DECISIONS.md`.

What I saw: `first_second_1080x1920.png` shows the camp as a brown rectangle with a small orange triangle fire, a bare wooden tray, and a beige ring. `deposit_5_1080x1920.png` shows one pink disc on that tray and the hunter's spear crossing the flame. `deposit_1080x1920.png` shows a short row of discs on the tray while more discs fly in from the tower. `fire.gd` builds four `CylinderMesh` cones, top radius 0, as the flame. SPEC 12.2 says the fire has logs, stones and a pan. `DECISIONS.md` records that the pan is left out until cooking in F4.1. SPEC 6.6 says pieces arc into the fire and the fire flares. The stills show discs landing on a tray beside a triangle.

Why a player would care: The pour is the end of every trip in this 60-second loop. If the destination is a tray of lids and an orange cone, the walk home has no picture of reward. Cooking is a later feature. The stand-in fire is already the thing the player walks toward.

### 9. The hunter holds a walking stick, and Field A sits far north of the camp

What: Outside a swing the spear is a stick. The opening frame is a dirt yard, a cone fire, and a hunter facing away. Field A in Config sits at z -16 to -32. SPEC 7 puts Field A at z -8 to -17. The walk out takes 10.90 s of the minute.

Where: `first_second_1080x1920.png`; `first_second_1080x2400.png`; `hunter_walk_1080x1920_sheet.png`; `north_forest_1080x1920.png`; `Config.MAP`; `Config.PLAYER["visual_scale"]`; `DECISIONS.md`.

What I saw: `Config.PLAYER["visual_scale"]` is 1.82. In `first_second_1080x1920.png` the hunter fills the middle of the frame. Six bears sit as cream lumps in the field, well north of the gate. The spear is a brown pole over the left shoulder, held like a walking stick. `hunter_walk_1080x1920_sheet.png` holds that stick for all twelve frames. SPEC 7 starts the player at (0, -3). `Config.MAP["player_start"]` is `(0.0, 0.0, -4.4)`. SPEC 7 puts Field A at z -8 to -17. `Config.MAP` holds `field_a_min_z` -32.0 and `field_a_max_z` -16.0. `DECISIONS.md` records repeated moves of Field A so the smoke trip median would clear a gate floor. `north_forest_1080x1920.png` puts the hunter among pines at the north edge, with two bears in the foreground looking at the camera. The spear tip is a small grey stub. The player walks into trees with the hunt behind them.

Why a player would care: The first second decides whether a stranger keeps watching. A hunter with a walking stick, six distant bears, and an empty dirt yard fail to say "walk up and hit those bears" as clearly as the owner's loop needs. The guide arrow is a later feature. The empty opening is already here. A player who walks north spends 11 seconds of the minute on a path, then ends among trees.

### 10. Combat, meat and the field run on numbers stretched away from SPEC 8.3 and SPEC 7

What: The core loop runs on widened reach, a slower swing, a taller meat pop, a longer pickup, and a Field A that sits deeper than SPEC 7. Those stretches exist so the bot and the stills can hit their gates. The pictures still fail.

Where: `Config.COMBAT`; `Config.CARRY`; `Config.MAP`; `Config.BEARS`; SPEC 7; SPEC 8.3; `DECISIONS.md`; smoke `trip_median_s` 16.27; probe `kill_z_median` -20.58.

What I saw: SPEC 8.3 asks for swing every 0.5 s, start within 2.4 m, hit within 2.2 m, meat pop 2.5 to 4 m/s up and 1 to 2 m/s sideways, flight 0.22 s. `Config.COMBAT` uses 0.62 s, 2.70 m and 3.30 m, plus `lock_slack` 0.8. `Config.CARRY` uses pop 10 to 11 m/s, flight 0.62 s, `flight_arc` 1.7 m. SPEC 7 puts Field A at z -8 to -17. `Config.MAP` holds `field_a_min_z` -32.0 and `field_a_max_z` -16.0. `DECISIONS.md` records that the field was moved, the reach widened, and the pour paced so the smoke trip median would clear a gate floor. The smoke trip median is 16.27 s. The phase gate asks for 12 to 45. The pictures of the strike, the hit, the burst and the pickup still miss. The probe kill z median is -20.58, inside a field whose south edge is already 16 m north of the camp.

Why a player would care: SPEC 2.1 lets a design detail change when a screenshot shows a better answer. These numbers were moved to keep a trip long enough and a spaced pack hittable. The player still sees a pole in empty snow, a cream hit, steaks beside the hood, and a slab in the air. A loop tuned for a bot median is a loop that is fun to watch only if the pictures of the hunt hold. They fail. Doubt on that point is enough to fail the kill point in SPEC 17.

## Verdict

Hunting and carrying are dull. The 60-second loop starts, the bot stays unstuck, and the pictures are a pale field with a large hunter. The minute is still a stuttering hunt, a swing whose blade sits in empty snow, a first hit with no readable flash, a kill that parks steaks beside the hood, a pickup that hangs a slab off an empty back, a candy-cane stack, and a pour that lasts about a second beside a cone fire. Doubt means FAIL.

VERDICT: FAIL
