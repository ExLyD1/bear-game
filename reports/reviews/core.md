# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `b07e8ea` (`wip(core): clear the burst, raise the spear, and open the kill [F3.5]`) on branch `cursor/bear-camp-complete-ea8f`. Workspace HEAD at review time was `b07e8eab9942374236788829b1aacb6482efc9bc`. Scope: 60 seconds of hunting and carrying. World, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and the stand-in fire. Cooking, customers, cash, pads, workers, the green guide arrow and the pulsing joystick hand are later features and were left out. Sound was not judged: this machine has no audio device, and the live run fell back to a dummy driver. There is no phone. Those two gaps are stated here and are not the reason for the verdict.

I opened and looked at every PNG. A few beats now read better than a staged still can hide: stacked meat reads as thick steaks with a pale rim, the capacity-5 tower sits on the pack, the official burst still catches steaks in the air, and a capacity-5 pour can reach the fire. The 60 seconds are still dull to watch. Live play still parks a steak on a bear. A FULL pack still leaves a steak on the snow by the hunter's boots. The hunt still happens in the pines at the north edge of a field stretched past SPEC 7. The fire is still two unshaded orange blobs. The 50-piece tower still swallows the hunter. Doubt is enough. This core fails the kill point in SPEC 17.

## What I reviewed and the evidence

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400). Filenames were ignored. The 2400 stills show the same hunt, stack, pour and fire as the 1920 stills, with more sky and dirt. I read `reports/shots/stats.json` and `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `tools/shots/take_shots.gd` and `DECISIONS.md`.

Commands I ran myself, after `. /workspace/.toolchain/env.sh`:

- `godot --headless --path /workspace --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

bot start mode=smoke seed=1 minutes=3.00
bot wrote res://reports/bot/smoke.json
```

The file reports `first_kill_s` 5.11666666666665, `trip_median_s` 14.7000000000117, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180.000000000035, `node_count` 589, `slowest_frame_ms` 16.6666666666667. `first_purchase_s` is 9999.0 because pads are a later phase.

- Extra probe under `reports/probe/` only: `godot --headless --path /workspace --fixed-fps 60 -s reports/probe/core_60s.gd`, a 60 s headless loop driven like the smoke bot. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

probe start
probe wrote res://reports/probe/core_60s.json
kills=10 first_kill=4.83 first_full=13.52 first_deposit=19.08 swings=23 deposits=15
walk_out=7.12 hunt=41.15 walk_home=7.72 deposit=1.10 other=2.93
max_loose=2 leftover_home_max=1 leftover_end=0 kill_z_median=-24.20 carried_end=5 trips=3 trip_median=14.95
```

- Burst and pour probe: `godot --headless --path /workspace --fixed-fps 60 -s reports/probe/burst_pour.gd`. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

burst_pour start
burst_pour wrote res://reports/probe/burst_pour.json
min_gap_air=2.06 min_gap_settled=1.24 on_bear_frames=0
first_deposit=16.60 pour_done=true fire_raw=5 max_pour_dist=2.64 min_pour_y=0.98
```

The probe counts a steak as "on a bear" only when the piece centre is close in XZ. The pictures still show a steak sitting on a bear's back, because a cream body is wider than that test. `min_gap_settled` 1.24 m is already inside `CARRY.bear_clear` 2.25 m.

- Windowed live capture: `xvfb-run -a -s "-screen 0 1280x2600x24" godot --path /workspace --windowed --resolution 1080x1920 --fixed-fps 60 --rendering-method gl_compatibility --rendering-driver opengl3 -s reports/probe/live_60s.gd`. Frames and log lines went to `reports/probe/live/`. The log through 34 s:

```
live_60s start
tick_00 t=0.02 carried=0 loose=0 z=-4.40 kills=0
tick_01 t=2.02 carried=0 loose=0 z=-12.80 kills=0
tick_02 t=4.02 carried=0 loose=0 z=-20.32 kills=0
burst t=5.02 carried=0 loose=2 z=-23.05 kills=1
tick_03 t=6.02 carried=0 loose=2 z=-22.76 kills=1
tick_04 t=8.02 carried=2 loose=0 z=-20.55 kills=1
tick_05 t=10.00 carried=4 loose=0 z=-20.69 kills=2
tick_06 t=12.00 carried=4 loose=2 z=-23.41 kills=3
full t=13.22 carried=5 loose=1 z=-22.75 kills=3
tick_07 t=14.00 carried=5 loose=1 z=-19.79 kills=3
tick_08 t=16.00 carried=5 loose=1 z=-11.76 kills=3
tick_09 t=18.00 carried=5 loose=1 z=-3.29 kills=3
pour t=18.43 carried=4 loose=1 z=-1.37 kills=3
tick_10 t=20.00 carried=0 loose=1 z=-6.30 kills=3
tick_11 t=22.00 carried=0 loose=1 z=-14.99 kills=3
tick_12 t=24.02 carried=0 loose=5 z=-21.08 kills=5
tick_13 t=26.02 carried=4 loose=1 z=-23.88 kills=5
tick_14 t=28.02 carried=5 loose=0 z=-16.53 kills=5
tick_15 t=30.02 carried=5 loose=0 z=-8.01 kills=5
tick_16 t=32.02 carried=0 loose=0 z=-1.78 kills=5
tick_17 t=34.02 carried=0 loose=0 z=-10.63 kills=5
```

`stats.json` reports clipped share at most `1e-05`, dark share 0.0, and 85 to 251 colours on every official PNG. Those numbers do not say whether the hunt is fun.

## What every official picture shows

The 1080x1920 and 1080x2400 pairs match. I describe the 1920 still and note only a real difference on 2400.

- `first_second_1080x1920.png` and `first_second_1080x2400.png`. The hunter stands at the north gate, seen from behind. The spear is a brown stick held upright, with a pale triangular blade. Three cream bears stand far up the snow, small against the pine wall. The campfire is two orange blobs on a grey lump, beside a brown tray and a ring of grey stones. A cream drop-zone circle sits on the dirt. The 2400 still adds more dark dirt at the bottom. The eye finds the hunter, then the distant bears. A stranger can tell to walk north. The fire does not look like a fire with logs and a pan.

- `bear_field_1080x1920.png` and `bear_field_1080x2400.png`. The hunter is through the gate, spear still upright. Six cream bears wander a wide snow field. The pines sit close behind them. A steak already rests on the fire tray from a previous stand-in. The field reads as a long walk into the trees.

- `mid_swing_1080x1920.png` and `mid_swing_1080x2400.png`. The hunter stands against a cream bear. The brown shaft crosses the bear's back. The pale blade is a small triangle past the head. Hunter and bear bodies touch. There is no clear gap of snow between them. The strike is aimed, and the two silhouettes still merge.

- `bear_hit_1080x1920.png` and `bear_hit_1080x2400.png`. Same framing as the mid-swing. The struck bear is paler. An orange spark and a white puff sit on its flank. The hunter still overlaps the bear. The hit keeps the animal on screen, and the contact is muddy.

- `meat_drop_1080x1920.png` and `meat_drop_1080x2400.png`. Two thick steaks with pale rims hang in the air beside the hunter. Orange sparks sit on a dying bear to the left. One steak sits over that bear's back, close enough that the cut and the cream fur share the same patch of screen. The burst is in the air. It does not clearly fly off the kill.

- `bear_death_1080x1920.png` and `bear_death_1080x2400.png`. Two steaks hang beside the hunter, readable as steaks. A dying bear lies on the left. Other bears stand close. The pines fill the top of the frame. The steaks are off the corpse in this still, unlike the live burst a second later.

- `meat_pickup_1080x1920.png` and `meat_pickup_1080x2400.png`. A `2/5` tag sits over the hunter. Two steaks are stacked on the pack. Two more steaks hang in the air, one to each side. A cream bear stands close on the left. The pickup reads. The hunter is still crowded by bears.

- `full_tag_1080x1920.png` and `full_tag_1080x2400.png`. A yellow `FULL` tag sits over a five-steak tower on the pack. A sixth steak sits on the snow beside the hunter's boots. The spear points at two bears. The leftover is the first extra thing the eye finds after the tag.

- `stack_5_1080x1920.png` and `stack_5_1080x2400.png`. Same FULL tower, seen from a three-quarter back view. The five steaks sit on the pack and read as steaks. The leftover steak is still on the snow by the boots. Bears stand to the right.

- `deposit_5_1080x1920.png` and `deposit_5_1080x2400.png`. The hunter stands in the drop-zone circle with a four-steak tower and a `4/5` tag. One steak hangs in the air toward the fire. The fire is still two orange blobs. A leftover steak sits on the snow in the field behind the fence. Bears wander that field. The pour aims at the fire. The leftover from the last trip is still visible.

- `deposit_1080x1920.png` and `deposit_1080x2400.png`. Capacity 18. A tall leaning tower, a `9/18` tag, and several steaks in a wide arc toward the fire. Some steaks sit on the dirt beside the fire and on the tray. The pour is a spray across the camp floor, not a tight drop into the flame.

- `north_forest_1080x1920.png` and `north_forest_1080x2400.png`. The hunter walks into a wall of pines. Two cream bears stand in the foreground, large and close. The spear is upright. This is the north edge of the hunt, not a distant backdrop.

- `stack_18_1080x1920.png` and `stack_18_1080x2400.png`. An 18-steak tower rises well above the hunter, with a `FULL` tag at the top. The hunter is small. Bears crowd the feet. The tower stays on screen. The hunter is no longer the first thing the eye finds.

- `stack_50_1080x1920.png` and `stack_50_1080x2400.png`. A 50-piece tower runs from the bottom of the hunter to the top of the frame, past the hills. The hunter is a small blue figure at the base. Bears are larger than the hunter. The tower stays on screen, as SPEC 6.5 asks, and it swallows the person carrying it.

- `hunter_walk_1080x1920_sheet.png` and `hunter_walk_1080x2400_sheet.png`. Twelve walk frames from behind. The spear stays a raised brown stick with a pale triangle. The walk cycle reads as steps. Bears wander nearby. The weapon never looks like a hunting spear from this camera.

- `hunter_swing_1080x1920_sheet.png` and `hunter_swing_1080x2400_sheet.png`. Twelve frames of a swing at `4/5`. The shaft crosses the bear. Orange sparks appear. In the last frames two steaks fly off, and one steak sits on the snow near the hunter. Hunter and bear stay in contact through the swing. A leftover steak is already on the ground while the pack is not yet full.

- `bear_death_1080x1920_sheet.png` and `bear_death_1080x2400_sheet.png`. Twelve frames of a kill. Early frames show steaks already in the air, including one over a nearby bear. The dying bear sinks. Later frames show steaks hanging beside the hunter, then dropping toward the snow. The fountain happens. Several frames still put a steak against a living bear.

- `stack_sway_1080x1920_sheet.png` and `stack_sway_1080x2400_sheet.png`. The filename says stack sway. The pictures show a tall FULL tower, closer to 18 than to 5, swaying as the hunter walks among bears. The hunter is small under the tower in every frame.

- `stack_sway_50_1080x1920_sheet.png` and `stack_sway_50_1080x2400_sheet.png`. Twelve frames of the 50-piece tower. The candy-cane column fills each cell. The hunter is a speck. The sway is visible as a lean. The person is not.

## A hard look at 60 seconds

Live play, Compatibility renderer, 1080x1920, seed-like bot walk, frames every 2 s plus burst, FULL and pour.

At 0 s the hunter stands at the gate. Three bears are in view, already far up the snow, with the pine wall behind them. The spear is a walking stick. The fire is two orange blobs. There is no guide arrow; that is a later feature.

By 2 s the hunter is already in the field, bodies close to two bears, spear still upright. At 4 s the hunter is among the pines, overlapping a bear, orange sparks on the cream flank. The first kill lands at 5.02 s, at z = -23.05. Two steaks hang in the air. One steak sits against a bear's back. At 6 s a steak sits on a living bear's head. The burst did not stay off the animals.

At 8 s the pack shows `2/5`. The tower sits on the pack. A bear's head is against the hunter's hip. At 10 s the pack shows `4/5`, four steaks on the back, hunter still in the pines, bears pressed in on both sides. At 12 s the pack is `4/5` with two loose steaks: one steak lies across a bear's back, another sits on the hunter's pack or hood. At 13.22 s the pack is FULL at z = -22.75, a leftover steak sits on the snow by the boots, and the spear points at a bear. Three bears dropped six steaks into a pack of five. The sixth steak stays on the snow.

From 14 s to 18 s the hunter walks home with a FULL tower. The leftover steak stays in the field. At 18.43 s the pour starts: one steak in the air toward the fire, four still on the back, FULL still showing, leftover still in the field. At 20 s the pack is empty and the hunter is already walking north again. The leftover steak is still on the snow in the field. At 22 s the hunter is back among bears, spear upright, leftover still visible.

The second trip repeats the first. At 24 s five steaks are loose on the snow at z = -21. At 26 s the pack is `4/5` at z = -23.88, hunter against a bear, pines filling the frame. At 28 s the pack is FULL and the hunter walks south. At 30 s the hunter is at the gate with FULL. At 32 s the pack is empty, the hunter stands by the fire, and five steaks sit in a pile on the tray beside the orange blobs. At 34 s the hunter is walking north again.

The headless 60 s probe agrees with that rhythm: 10 kills, first kill 4.83 s, first FULL 13.52 s, first deposit 19.08 s, 3 trips, trip median 14.95 s, kill z median -24.20 m, leftover home max 1. About 7 s of each trip is the walk out, 8 s the walk home, and 41 s of the minute is hunting. The smoke bot's 3-minute trip median is 14.70 s, under the 15 to 30 s floor in SPEC 6.2.

What a stranger sees in that minute: a long walk into the trees, bodies stuck together, steaks that sometimes land on bears, a leftover steak every time the pack fills, a walk home, a pour into a blob fire, and the same walk again. The tower on the back is the best part. The hunt around it is a commute with clutter. That is dull. SPEC 17 says a dull core fails.

What already works, and is not enough: meat reads as steaks; the capacity-5 tower sits on the pack; the official `meat_drop` still catches steaks in the air; a capacity-5 pour can put steaks on the fire tray; the bot never stuck and never threw a script error.

## The ten worst problems

### 1. A steak still sits on a bear during live hunting

- **What:** The burst and the settle still put meat on a cream body.
- **Where:** Live frames `reports/probe/live/burst_05.02.png`, `tick_03_06.02.png`, `tick_06_12.00.png`. Official `meat_drop_1080x1920.png` and the death contact sheet. `src/systems/meat_pool.gd` `_on_bear_died` and `_clear_spot`. Probe `min_gap_settled` 1.24 m against `CARRY.bear_clear` 2.25 m.
- **What I saw:** At 5.02 s a steak hangs against a bear's back. At 6.02 s a steak sits on a living bear's head. At 12.00 s a steak lies across a bear's back while the pack is `4/5`. The official burst still puts one steak over the dying bear.
- **Why a player would care:** The kill is supposed to throw meat off the animal. Meat on a bear looks like a bug, and the pickup then means walking into the herd to peel steaks off fur.

### 2. A FULL pack still leaves a steak on the snow by the boots

- **What:** Three polar bears drop six steaks into a starting pack of five. The sixth steak stays at the hunter's feet.
- **Where:** Official `full_tag_1080x1920.png`, `stack_5_1080x1920.png`, and the foot crops. Live `full_13.22.png` at t = 13.22 s, carried 5, loose 1, z = -22.75. SPEC 6.4 polar meat 2, SPEC 6.5 capacity 5. Headless 60 s `leftover_home_max` 1.
- **What I saw:** The yellow FULL tag is up. Five thick steaks sit on the pack. A sixth steak sits on the snow beside the boots, close enough to step on. The same leftover is in the live FULL frame.
- **Why a player would care:** FULL is the cue to walk home. A steak sitting at the feet says the pack is not really full, or that the game dropped something. The walk home starts with unfinished business on the snow.

### 3. The hunter still overlaps the struck bear

- **What:** The strike silhouette is two bodies in one lump.
- **Where:** Official `mid_swing_1080x1920.png` and `bear_hit_1080x1920.png`, plus the body crops. Live `tick_02_04.02.png`, `tick_03_06.02.png`, `tick_05_10.00.png`. `Config.BEARS.player_gap` is 2.85 m, and the pictures still show contact.
- **What I saw:** In the mid-swing still the hunter's blue torso sits against the bear's cream flank, with no snow gap. The hit still is the same overlap, plus a spark. Live frames at 4 s, 6 s and 10 s show a bear's head against the hunter's hip or pack.
- **Why a player would care:** SPEC 12.2 says the swing is seen ten thousand times. If the hunter and the bear share one outline, the strike does not read, and the hit does not feel like a hit.

### 4. Field A still runs to the treeline

- **What:** The close field sits in the pines, past the SPEC 7 band.
- **Where:** SPEC 7 Field A is z -8 to -17. `Config.MAP.field_a_min_z` is -25.0 and `field_a_max_z` is -13.0. Live kills at z = -23.05 and z = -22.75. Headless kill z median -24.20 m. Live frames from 4 s onward, and official hunt stills, all show the pine wall immediately behind the bears. `DECISIONS.md` keeps Field A at z -13 to -25 so the trip length holds.
- **What I saw:** After two seconds the hunter is already among trees. Every kill frame has pines filling the top of the screen. The north-forest still is the same wall of trees, with bears in front of it.
- **Why a player would care:** The first minute is a walk into a forest, then a fight in the trees, then a long walk home. SPEC 6.2 wants a 15 to 30 s trip. Stretching the field to hold that number makes the hunt a commute.

### 5. The campfire is still two unshaded orange blobs

- **What:** The pour target does not look like a fire.
- **Where:** Official `first_second`, `deposit_5`, `deposit`, and the fire crop. Live `tick_00`, `tick_16_32.02.png`. `src/systems/fire.gd` builds unshaded sphere flames. SPEC 12.2: the fire has logs, stones and a pan.
- **What I saw:** Two flat orange teardrops sit on a grey lump, inside a ring of grey stones, beside a brown tray. There are no logs and no pan. After a pour, steaks pile on the tray while the blobs stay the same.
- **Why a player would care:** The walk home ends at this object. If the destination looks like a placeholder, the carry loop has no payoff to watch.

### 6. Combat and meat numbers are still stretched past SPEC 8.3

- **What:** Reach, cadence, burst height and pickup flight do not match the spec table.
- **Where:** `Config.COMBAT`: `swing_interval` 0.62 (SPEC 0.5), `start_range` 3.05 (SPEC 2.4), `hit_radius` 3.30 (SPEC 2.2). `Config.CARRY`: `pop_up_min` 9.4 and `pop_up_max` 10.2 (SPEC 2.5 to 4.0), `flight` 0.62 (SPEC 0.22). SPEC 8.3.
- **What I saw:** Swings start from a gap, then the bodies close until they overlap. Steaks hang in the air long enough for a still to catch them, then take a slow arc onto the pack. The 60 s probe counted 23 swings for 10 kills.
- **Why a player would care:** A slow swing and a long meat flight make the hunt feel delayed. SPEC 8 says these numbers come from the economy model. Stretching them to hide a picture problem changes the rhythm of the only loop that exists.

### 7. The 50-piece tower still swallows the hunter

- **What:** The camera pulls back until the player is a speck under the stack.
- **Where:** Official `stack_50_1080x1920.png`, `stack_50_1080x2400.png`, both `stack_sway_50` sheets, and the hunter crop. `Config.CAMERA.look_lift` 2.60 and `stack_zoom` 0.55. SPEC 6.5 wants 50 absurdly tall and on screen. SPEC 12.1 wants the player to be the first thing the eye finds.
- **What I saw:** The tower runs off the top of the hunter and past the hills. The hunter is a small blue figure. Bears beside the hunter are larger than the hunter. The sway sheets repeat that framing twelve times.
- **Why a player would care:** The stack is the star, and the player still has to be findable. A stranger watching a full pack sees a candy cane, not a hunter carrying meat. Capacity 50 is later, and the stills for this phase already show the framing.

### 8. The capacity-18 pour still sprays steaks onto the dirt

- **What:** Pieces leave the tower in a wide arc and land around the fire, not in it.
- **Where:** Official `deposit_1080x1920.png` and `deposit_1080x2400.png`, and the deposit-18 fire crop. `src/systems/deposit.gd` aims at the tray offset, with `deposit_arc` 0.42 and `deposit_bow` 0.35. Probe `max_pour_dist_to_fire` 2.64 m.
- **What I saw:** Several steaks hang over the dirt path and the snow edge. Two steaks sit on the dirt beside the fire. Other steaks sit on the tray. The flame is not the place the meat arrives.
- **Why a player would care:** SPEC 6.6 says pieces arc into the fire. A spray onto the dirt looks like dropped inventory. Capacity 18 is the third pack upgrade, and this phase already photographs that pour.

### 9. From the game camera the spear is still a walking stick

- **What:** Most of the minute the weapon is a brown shaft held upright, with a pale triangle.
- **Where:** Official `first_second`, `bear_field`, both walk sheets. Live `tick_00`, `tick_01`, `tick_11`, `tick_16`. The swing stills show a better horizontal strike, and that pose is a small part of the minute.
- **What I saw:** At the gate, on the walk out, on the walk home, and after the pour, the spear stands up beside the hood like a staff. The pale blade reads as a flag, not a point. Only the swing frames lay the shaft across a bear.
- **Why a player would care:** The hunter is a hunter because of the spear. If the weapon looks like a walking stick for the walk and the carry, the character does not read as hunting, even when the swing itself is better.

### 10. The trip is a commute with a leftover, and the median is under 15 s

- **What:** The 60 seconds are walk, overlap, leftover, walk, pour, repeat. The measured trip is short of SPEC 6.2.
- **Where:** Live log: first kill 5.02 s at z = -23.05, FULL 13.22 s at z = -22.75, pour 18.43 s, second FULL 28.02 s, second pour 32.02 s. Headless 60 s: walk_out 7.12 s, walk_home 7.72 s, hunt 41.15 s, trip median 14.95 s. Smoke `trip_median_s` 14.7000000000117. SPEC 6.2: one trip takes 15 to 30 seconds. SPEC 6.3: FULL at 12 s, pour at 20 s.
- **What I saw:** After the first pour the leftover steak is still in the field. The second trip walks past it, fills the pack again in the pines, and walks home again. The tower sway is the only lively motion on the walk. The fire does not flare in a way the stills can show as a reward.
- **Why a player would care:** SPEC 17 says to look hard at 60 seconds, and that nothing later repairs a dull core. A stranger watching this minute sees a fetch loop with clutter, not a hunt that is fun to watch.

## What this review does not fail for

Sound cannot be checked on this machine. A phone cannot be checked. Later features (cooking, customers, cash, pads, the guide arrow) are out of scope. The verdict is about hunting and carrying as they look now.

The official burst still is no longer a late picture of steaks already on the snow. The capacity-5 tower sits on the pack. Meat reads as steaks. Those fixes are real, and they do not make the minute fun.

VERDICT: FAIL
