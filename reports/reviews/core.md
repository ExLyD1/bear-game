# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `c04cae3` (`wip(core): fit the tall stack and clear the hit [F3.5]`) on branch `cursor/bear-camp-complete-ea8f`. Scope: 60 seconds of hunting and carrying. World, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and the stand-in fire. Cooking, customers, cash, pads, workers, the green guide arrow and the pulsing joystick hand are later features and were left out. Sound was not judged. There is no phone.

Hunting and carrying are dull. A stranger watching 60 seconds sees a hunter who holds a pole, a strike that points past the bear, two pink discs sitting on the hood, a pickup that hangs as a giant lid in the trees, a candy-cane tower, and a one-second dump at a cone fire. The loop starts: first kill at 4.13 s, first FULL at 11.68 s, first deposit at 17.32 s. The minute then spends 34.97 s inside the field, 9.90 s walking out, 11.17 s walking home, and 1.10 s in the drop zone. The beats that should be fun to watch do not read from the game camera. I would not hand this core loop to a paying player today.

## What I reviewed and the evidence

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400). I read `reports/shots/stats.json` and `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/bear_field.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `src/systems/steak.gd`, `src/ui/camera_rig.gd`, `src/ui/feedback.gd`, `scenes/player/player.gd`, `tools/blender/make_hunter.py`, `tools/blender/make_meat.py`, `tools/shots/take_shots.gd` and `tools/bot/run_bot.gd`.

Commands I ran myself:

- `godot --headless --path /workspace --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

bot start mode=smoke seed=1 minutes=3.00
bot wrote res://reports/bot/smoke.json
```

The file reports `first_kill_s` 4.13333333333332, `trip_median_s` 14.9666666666738, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180.000000000035, `node_count` 587, `slowest_frame_ms` 16.6666666666667.

- Extra probe under `reports/` only: `godot --headless --path /workspace --fixed-fps 60 -s reports/probe/core_60s.gd`, a 60 s headless loop driven like the smoke bot. Output:

```
probe start
probe wrote res://reports/probe/core_60s.json
kills=10 first_kill=4.13 first_full=11.68 first_deposit=17.32 swings=27 deposits=15
walk_out=9.90 hunt=34.97 walk_home=11.17 deposit=1.10 other=2.88
max_loose=3 leftover_home_max=2 leftover_end=2 kill_z_median=-24.23 carried_end=3 trips=3 trip_median=17.30
```

Visual claims use the official stills. The 60-second timing uses the headless probe and the smoke bot. `stats.json` reports `dark` 0.0 on every picture and `clipped` at most 3e-05. Distinct colours after the 4-bit reduction sit between 97 and 292. The pictures are not a white rectangle. They are a pale field with a large hunter and small bears.

## SPEC 17: a hard look at 60 seconds

SPEC 17 says to look hard at 60 seconds of play before building the economy, and that nothing later repairs a dull core. In those 60 seconds the hunter walked out for 9.90 s, hunted for 34.97 s, walked home for 11.17 s, stood in the drop zone for 1.10 s, and spent 2.88 s on other movement. Hunting is more than half the minute. That hunt is 27 swings and 10 kills. Polar bears have 3 health, so 10 kills need 30 hits. The hunter stands among the pack, waits for meat, and swings again. The interesting beats (burst, pickup, stack, pour) are short, and the stills that were taken to show them miss.

`first_second_1080x1920.png` and `first_second_1080x2400.png` put the hunter at the gate with the spear as a walking stick. Six cream bears sit in the field. SPEC 6.3 wants three bears in view and first swings at 5 s. The first kill is at 4.13 s. SPEC 6.3 also wants the stack at 5 by 12 s and the pour at 20 s. The probe hit FULL at 11.68 s and the first deposit at 17.32 s. The clock is close. The pictures of those beats are not.

The smoke trip median is 14.97 s. SPEC 6.2 asks for 15 to 30 s for the whole game, including cash. The 60 s probe trip median is 17.30 s. Length is not the failure. The failure is that watching the hunt and the carry is dull.

Hunting and carrying are dull. The kill, the pickup, the stack and the pour do not carry a minute that is mostly standing in a pack and waving a spear.

## Ten worst problems

### 1. The official strike still points the spear past the bear

What: The strike that SPEC 12.2 says is seen ten thousand times does not land on the bear in the still taken for that beat. The spear is a long pole aimed at empty snow.

Where: `mid_swing_1080x1920.png`; `mid_swing_1080x2400.png`; `bear_hit_1080x1920.png`; `bear_hit_1080x2400.png`; `hunter_swing_1080x1920_sheet.png`; `tools/shots/take_shots.gd`; `tools/blender/make_hunter.py` KEYS; `src/systems/player_combat.gd`; `Config.COMBAT`.

What I saw: `take_shots.gd` waits `damage_at` plus 3 frames after the first swing, then saves `mid_swing`. In `mid_swing_1080x1920.png` the hunter faces the camera-left. A cream bear stands immediately in front of the hunter. The spear is a thick brown pole pointing left, away from that bear, with the blade over empty snow. `bear_hit_1080x1920.png`, taken 5 frames after the first hit, shows the same pose: spear left, bear in front, no blade on the body. `hunter_swing_1080x1920_sheet.png` is twelve frames of a later swing with `2/5` already on the tag. Some frames put the spear near a bear. Several frames point the spear at empty snow or across the hunter's coat. `make_hunter.py` KEYS put contact at clip time 0.29 with spear yaw -62 and pitch 22. `Config.COMBAT` uses `swing_interval` 0.62, `start_range` 2.70 and `hit_radius` 3.30. SPEC 8.3 asks for 0.5 s, 2.4 m and 2.2 m. Damage still applies. The picture of the hit does not show a hit.

Why a player would care: Automatic swings are the whole fight. If the blade does not meet the bear, the player has no picture of why the animal flinched. A player watching the hunt sees a hunter waving a stick beside animals that react for no visible reason.

### 2. The pickup still hangs a giant pink lid in the trees

What: The still taken to show meat flying to the stack shows a huge pink disc among the pines, far above and left of the hunter, and a second disc at the hunter's feet.

Where: `meat_pickup_1080x1920.png`; `meat_pickup_1080x2400.png`; `src/systems/meat_pool.gd` `_fly` path and `readable_flight()`; `Config.CARRY["flight"]`, `flight_arc`, `flight_side`, `fly_scale`, `rest_tilt`.

What I saw: `take_shots.gd` waits until `readable_flight()` is true, then saves `meat_pickup`. `readable_flight()` asks for a flying steak with `u` between 0.42 and 0.70 and `y` above 3.4 m. In `meat_pickup_1080x1920.png` one pink disc sits in the upper-left trees, larger than a bear's head. A second pink disc sits against the hunter's right foot and the spear. The stack is not in the picture. The hunter faces away. Two bears stand in the foreground. SPEC 6.5 says meat flies to the player when within 1.6 m. SPEC 8.3 asks for a 0.22 s flight. `Config.CARRY["flight"]` is 0.62. `flight_arc` is 4.4 and `flight_side` is 2.35, so the piece climbs more than 4 m and bows 2.35 m off the hunter. `rest_tilt` is -1.05, so the cut faces the camera as a lid. The still caught that lid in the treeline.

Why a player would care: The flight is the beat between the kill and the tower. If the piece reads as a disc stuck in the trees, the player does not see the pack fill. The hunt becomes a series of pink stickers, one of them floating in the forest.

### 3. The kill still puts two pink discs on the hunter's hood

What: Polar bears drop two pieces. The burst still shows those pieces as pink ovals sitting on the hunter's head. There is no fountain a stranger can read as meat leaving the body.

Where: `meat_drop_1080x1920.png`; `meat_drop_1080x2400.png`; `bear_death_1080x1920.png`; `bear_death_1080x1920_sheet.png`; `src/systems/meat_pool.gd` `_on_bear_died`; `Config.CARRY`; `Config.BEARS["polar_meat"]`.

What I saw: `take_shots.gd` waits 18 frames after the first kill, then saves `meat_drop`. In `meat_drop_1080x1920.png` two pink discs sit on either side of the blue hood, like earmuffs. A white ring lies on the snow around the hunter. The dying bear is a full-size lump in the foreground. A living bear stands to the left. `bear_death_1080x1920.png`, 8 frames later, shows one pink blob on the hunter's right shoulder. The death sheet does show discs in the air across twelve frames, then discs on the snow and on the hunter. The single stills that a critic is asked to judge show meat stuck to the player. SPEC 6.4 asks for meat that flies out in an arc. SPEC 8.3 asks for a pop of 2.5 to 4 m/s up and 1 to 2 m/s sideways. `Config.CARRY` uses `pop_up_min` 10.0, `pop_up_max` 11.0, `burst_off` 2.15 and `land_beside` 1.45. The code aims the pieces beside the hunter. The stills show them covering the hunter.

Why a player would care: The burst is the reward for the kill. Two discs stuck to the hood look like a glitch. A player cannot see meat leave the body, and cannot tell the drop from a hit spark.

### 4. The minute is 35 seconds of a stuttering hunt

What: More than half of the first 60 seconds is spent inside Field A. The hunter walks in, waits, swings, waits for meat, and swings again. The fight does not flow.

Where: 60 s probe; `src/systems/player_combat.gd` `_meat_waiting`, `_pack_still_closing`, `_meat_budget`; `Config.CARRY["collect_hold"]`, `flight`; `Config.COMBAT["swing_interval"]`; `Config.BEARS["polar_hp"]`; `hunter_walk_1080x1920_sheet.png`; `bear_field_1080x1920.png`.

What I saw: The probe reports `hunt=34.97`, `swings=27`, `kills=10`. Ten polar bears at 3 health need 30 hits. `player_combat.gd` holds the next swing while any steak is flying, and while settled meat within `collect_hold` 4.0 m can still fit. Flight lasts 0.62 s. The first swing also waits up to 0.70 s for a closing pack. `_meat_budget` leaves a bear standing when a kill would spill more than one steak. `hunter_walk_1080x1920_sheet.png` is twelve frames of the hunter walking a pale path toward small bears, spear held as a stick. `bear_field_1080x1920.png` is the same path from closer: a large hunter, a long empty strip of snow, and bears that still sit as distant lumps. Median kill z in the probe was -24.23. Field A in `Config.MAP` runs from z -16 to z -32.

Why a player would care: SPEC 6.1 says movement is the only verb. A hunt that spends most of the minute standing in a pack, holding the spear while discs settle, feels like waiting. Watching 35 seconds of that stutter is dull. Later cash and pads cannot make the swing land or the wait disappear.

### 5. The pour lasts about a second, and leftover steaks stay on the path

What: Standing in the drop zone should pour the stack one piece at a time, speeding up, with pieces arcing into the fire. The 60 s probe spent 1.10 s depositing. The stills show leftover steaks on the snow path while the hunter is already home.

Where: `deposit_5_1080x1920.png`; `deposit_5_1080x2400.png`; `deposit_1080x1920.png`; `full_tag_1080x1920.png`; `src/systems/deposit.gd`; `Config.COOKING`; 60 s probe.

What I saw: The probe reports `deposit=1.10`, `deposits=15`, `leftover_home_max=2`, `leftover_end=2`, `max_loose=3`. `deposit_5_1080x1920.png` shows the hunter in the beige ring, tag `2/5`, a short stack, the spear held as a horizontal bar through the fire, and three pink discs sitting on the snow path north of the gate. White puffs mark where more pieces were. `full_tag_1080x1920.png` shows FULL, a five-piece stack, and a leftover disc on the snow to the right of the hunter. `deposit_1080x1920.png` is a staged 18-capacity pour: tag `9/18`, a tall tower still on the back, and a trail of pink discs arcing across the snow toward the fire, with pieces sitting on the path and near the bears. SPEC 6.6 asks the pour to speed up from 0.08 s to 0.02 s per piece. `Config.COOKING["deposit_total"]` is 0.8 s for a full stack. SPEC 6.5 lets leftover meat stay 60 s. The picture of coming home is a littered field and a short dump.

Why a player would care: Coming home with a full pack is the payoff of the hunt. A one-second dump, with steaks still lying on the path behind, feels like dropping inventory into a bin and leaving the mess. The player does not get a show, and the next trip starts with a scavenger walk.

### 6. The stack is a candy-cane spiral, and a 50-piece tower owns the frame

What: The tower on the back is the star of the game. In the stills it is a column of overlapping pink-and-white bands. At 18 and 50 pieces the tower is the first thing the eye finds. The hunter is a blue figure at the base.

Where: `stack_5_1080x1920.png`; `stack_18_1080x1920.png`; `stack_50_1080x1920.png`; `stack_sway_1080x1920_sheet.png`; `stack_sway_50_1080x1920_sheet.png`; `src/systems/carry.gd`; `Config.CARRY["stack_scale"]`, `stack_piece_h`, `stack_tilt`, `stack_side`; `Config.PLAYER["visual_scale"]`; `Config.CAMERA["stack_zoom"]`.

What I saw: `stack_5_1080x1920.png` shows five thick steaks with pale rims, packed into a leaning candy cane behind the hunter's hood, with FULL above and a leftover steak on the snow. `stack_18_1080x1920.png` and `stack_50_1080x1920.png` show the same spiral, taller. At 50 the FULL tag sits at the top of the portrait and the tower fills the frame from the hunter to the sky. The hunter is still on screen. The tower is what the eye finds first. SPEC 12.1 says the player must be the first thing the eye finds in every screenshot. The sway sheets show the tower leaning as the hunter runs. Individual pieces do not read as a spring of separate steaks; the spiral tips as one candy cane. `carry.gd` draws stack pieces at `stack_scale` 1.42, offsets the tower `stack_side` 0.72 m, leans each piece `stack_tilt` -0.92 rad, and now springs each piece with `stack_piece_lag` 0.28. `stack_zoom` is 0.15, matching SPEC 7's 15 percent. The pieces still merge into stripes.

Why a player would care: SPEC 6.5 says the stack is the star, one column, a slight random turn per piece, swaying like a spring. A player who sees a candy cane cannot see steaks pile up. A 50-piece tower that hides the hunter hides the body the player is moving. The walk home is half the trip. The only thing to watch on that walk is the tower.

### 7. The stand-in fire is orange cones and a tray of discs

What: The drop zone payoff is a wooden tray beside four unshaded cones. Poured meat reads as pink lids on a plank. The fire does not look like a place meat cooks.

Where: `deposit_5_1080x1920.png`; `deposit_1080x1920.png`; `first_second_1080x1920.png`; `src/systems/fire.gd` `_build_flames`; `Config.COOKING`; `DECISIONS.md`.

What I saw: `first_second_1080x1920.png` shows the camp as a brown rectangle with a small orange triangle fire, a bare wooden tray, and a beige ring. `deposit_5_1080x1920.png` shows two pink discs on that tray and the hunter's spear crossing the flame. `deposit_1080x1920.png` shows a short row of discs on the tray while more discs fly in from the tower. `fire.gd` builds four `CylinderMesh` cones, top radius 0, as the flame. SPEC 12.2 says the fire has logs, stones and a pan. `DECISIONS.md` records that the pan is left out until cooking in F4.1. SPEC 6.6 says pieces arc into the fire and the fire flares. The stills show discs landing on a tray beside a triangle.

Why a player would care: The pour is the end of every trip in this 60-second loop. If the destination is a tray of lids and an orange cone, the walk home has no picture of reward. Cooking is a later feature. The stand-in fire is already the thing the player walks toward.

### 8. The hunter is drawn at 2.05, the bears at 0.80, and the spear is a walking stick

What: The player is a giant blue figure. Polar bears read as cubs. Outside a swing the spear is a diagonal stick. The opening frame is a dirt yard, a cone fire, and a hunter facing away.

Where: `first_second_1080x1920.png`; `first_second_1080x2400.png`; `hunter_walk_1080x1920_sheet.png`; `full_tag_1080x1920.png`; `north_forest_1080x1920.png`; `Config.PLAYER["visual_scale"]`; `Config.BEARS["body_scale"]`; `scenes/player/player.gd`; `Config.MAP["player_start"]`.

What I saw: `player.gd` scales the hunter mesh by `visual_scale` 2.05. `bear.gd` scales the bear body by `body_scale` 0.80. In `first_second_1080x1920.png` the hunter fills the middle of the frame. Six bears sit as small cream lumps in the field. The spear is a brown pole over the left shoulder. The camp dirt is a flat brown. SPEC 7 starts the player at (0, -3). `Config.MAP["player_start"]` is `(0.0, 0.0, -4.4)`. `hunter_walk_1080x1920_sheet.png` holds the spear as a stick for all twelve frames. `full_tag_1080x1920.png` shows the hunter facing the camera, spear across the body, FULL over a candy cane. `north_forest_1080x1920.png` puts the hunter among pines at the north edge, with two bears in the foreground looking at the camera. SPEC 12.1 asks for warm light and warm colours inside the fence. The camp dirt is a flat brown.

Why a player would care: The first second decides whether a stranger keeps watching. A giant hunter with a walking stick, cub-sized bears, and an empty dirt yard do not say "walk up and hit those bears" as clearly as the owner's loop needs. The guide arrow is a later feature. The empty opening is already here. A player who walks north ends up among trees with the hunt behind them.

### 9. Hit and death stills do not show a flash, a fountain, or a body leaving

What: SPEC 6.4 and SPEC 14 ask each hit for a white flash, squash, push and snow burst, and each death for a pop, a meat arc, and a body that sinks in 0.8 s. The stills taken for those beats do not show that show.

Where: `bear_hit_1080x1920.png`; `bear_death_1080x1920.png`; `bear_death_1080x1920_sheet.png`; `src/systems/bear.gd` `take_hit` and `_step_death`; `Config.BEARS["flash_alpha"]`, `flash_time`, `death_sink`; `src/ui/feedback.gd`.

What I saw: `bear_hit_1080x1920.png` is taken 5 frames after the first hit. Flash time is 0.14 s, so the flash should still be on. The bear in front of the hunter is cream. I do not see a white flash, a squash, or orange sparks in that still. `bear_death_1080x1920.png` shows the dying bear still full size in the foreground, a pink blob on the hunter's shoulder, and no readable sink. The death sheet shows the death clip: the bear lies down, discs appear, snow puffs show, and the body is still present across the second. `bear.gd` flashes with `flash_alpha` 0.28 and `flash_emit` 0.32. Health pips are gone; `_draw_pips` writes zeros. The fight now has no bar and no readable flash. The player is left with a spear that misses and a bear that stays cream.

Why a player would care: Hitting bears has to feel good before the economy exists. If the hit still looks like a hunter standing next to an unchanged bear, the three hits that fill a polar kill have no picture. The death that should burst and sink looks like a bear lying in the snow while meat sticks to the hunter.

### 10. Combat, meat and the field were stretched away from the numbers the loop was designed around

What: The core loop runs on widened reach, a slower swing, a taller meat pop, a longer pickup, and a Field A that sits deeper than SPEC 7. Those stretches exist so the bot and the stills can hit their gates. The pictures still fail.

Where: `Config.COMBAT`; `Config.CARRY`; `Config.MAP`; `Config.BEARS`; SPEC 7; SPEC 8.3; `DECISIONS.md`; smoke `trip_median_s` 14.97; probe `kill_z_median` -24.23.

What I saw: SPEC 8.3 asks for swing every 0.5 s, start within 2.4 m, hit within 2.2 m, meat pop 2.5 to 4 m/s up and 1 to 2 m/s sideways, flight 0.22 s. `Config.COMBAT` uses 0.62 s, 2.70 m and 3.30 m, plus `lock_slack` 0.8. `Config.CARRY` uses pop 10 to 11 m/s, flight 0.62 s, `flight_arc` 4.4 m. SPEC 7 puts Field A at z -8 to -17. `Config.MAP` holds `field_a_min_z` -32.0 and `field_a_max_z` -16.0. `DECISIONS.md` records that the field was moved, the reach widened, and the pour paced so the smoke trip median would clear a gate floor. The smoke trip median is 14.97 s. The phase gate asks for 12 to 45. The pictures of the strike, the burst and the pickup still miss. The probe kill z median is -24.23, in the deep half of a 16 m field.

Why a player would care: SPEC 2.1 lets a design detail change when a screenshot shows a better answer. These numbers were moved to keep a trip long enough and a spaced pack hittable. The player still sees a missed strike, discs on the hood, and a lid in the trees. A loop tuned for a bot median is not the same as a loop that is fun to watch. Doubt on that point is enough to fail the kill point in SPEC 17.

## Verdict

Hunting and carrying are dull. The 60-second loop starts, the bot does not get stuck, and the pictures are not a white rectangle. The minute is still a stuttering hunt, a swing that points past the bear, a kill that puts discs on the hood, a pickup that hangs in the trees, a candy-cane stack, and a pour that lasts about a second beside a cone fire. Doubt means FAIL.

VERDICT: FAIL
