# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `8b2df7e` (`wip(core): thicken steaks, seat the tower, and bring the hunt closer [F3.5]`) on branch `cursor/bear-camp-complete-ea8f`. Workspace HEAD at review time was `8b2df7e8f752362ab45333991b58e5f5d12edcb5`. Scope: 60 seconds of hunting and carrying. World, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and the stand-in fire. Cooking, customers, cash, pads, workers, the green guide arrow and the pulsing joystick hand are later features and were left out. Sound was not judged. There is no phone. Those two gaps are stated here and are not the reason for the verdict.

I opened and looked at every PNG. Several beats now read: the strike crosses the bear, the hit keeps the cream animal, stacked meat reads as thick steaks, the capacity-5 tower sits on the pack, and a capacity-5 pour reaches the fire. The 60 seconds are still dull to watch. The official burst still misses the fountain. The death sheet puts steaks on bear heads. Leftover steaks sit on the snow beside a FULL pack. The spear is a walking stick for most of the minute. The hunt still runs to the treeline of a field stretched past SPEC 7. Doubt is enough. This core fails the kill point in SPEC 17.

## What I reviewed and the evidence

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400). Filenames were ignored. The 2400 stills show the same hunt, stack, pour and fire as the 1920 stills, with more sky and dirt. I read `reports/shots/stats.json` and `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `src/systems/steak.gd`, `tools/shots/take_shots.gd` and `DECISIONS.md`.

Commands I ran myself:

- `godot --headless --path /workspace --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

bot start mode=smoke seed=1 minutes=3.00
bot wrote res://reports/bot/smoke.json
```

The file reports `first_kill_s` 4.49999999999999, `trip_median_s` 15.3166666666659, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180.000000000035, `node_count` 589, `slowest_frame_ms` 16.6666666666667.

- Extra probe under `reports/probe/` only: `godot --headless --path /workspace --fixed-fps 60 -s reports/probe/core_60s.gd`, a 60 s headless loop driven like the smoke bot. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

probe start
probe wrote res://reports/probe/core_60s.json
kills=10 first_kill=4.83 first_full=10.97 first_deposit=15.53 swings=24 deposits=15
walk_out=7.93 hunt=39.58 walk_home=8.45 deposit=1.10 other=2.95
max_loose=4 leftover_home_max=3 leftover_end=0 kill_z_median=-20.96 carried_end=5 trips=3 trip_median=15.52
```

- Stack-slot probe: `godot --headless --path /workspace --fixed-fps 60 -s reports/probe/stack_slots.gd`. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

stack probe start
elapsed=13.30 carried=5 hunter=(5.467659, 0.0, -15.99668) shelf=(5.193757, 2.407296, -16.58406)
visual_scale=1.82 stack_base=2.366 stack_back=0.728 stack_side=0.120
piece_0 pos=(5.302513, 2.407296, -16.63478) visible=true dist_to_shelf=0.120 dy=2.407 dx=-0.165 dz=-0.638
piece_1 pos=(5.339351, 2.846696, -16.67299) visible=true dist_to_shelf=0.471 dy=2.847 dx=-0.128 dz=-0.676
piece_2 pos=(5.427909, 3.286096, -16.7142) visible=true dist_to_shelf=0.919 dy=3.286 dx=-0.040 dz=-0.718
piece_3 pos=(5.581037, 3.725496, -16.68041) visible=true dist_to_shelf=1.377 dy=3.725 dx=0.113 dz=-0.684
piece_4 pos=(5.775362, 4.164896, -16.58403) visible=true dist_to_shelf=1.851 dy=4.165 dx=0.308 dz=-0.587
```

- Burst and pour probe: `godot --headless --path /workspace --fixed-fps 60 -s reports/probe/burst_pour.gd`. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

burst_pour start
burst_pour wrote res://reports/probe/burst_pour.json
min_gap_air=0.85 min_gap_settled=0.41 on_bear_frames=69
first_deposit=17.25 pour_done=true fire_raw=5 max_pour_dist=2.61 min_pour_y=0.98
```

After the capacity-5 pour the fire holds 5 raw pieces. Rack pieces sit near x -3.3 to -3.7, z -2.4, beside the fire at (-2.0, -2.2). The pour itself is not the fail. The burst is.

`stats.json` lists every still at the named size. Clip and dark shares stay at or under 0.00001. Colour counts run from 85 (`north_forest_1080x1920.png`) to 262 (`bear_death_1080x1920_sheet.png`).

## What every picture shows

**first_second, both sizes.** The hunter stands at the open north gate, back to camera, wooden pack empty. The spear is a dark stick with a pale blade, held out to the left like a walking stick. Camp ground is dark grey on 1920 and brown dirt on 2400. The fire is two unshaded orange blobs over a brown box, ringed by grey rocks, with an empty brown table to the left. Six cream bears stand in two clumps on the snow. Pines and a grey ridge close the north. A cream joystick ring sits at the bottom. No green arrow, no pulsing hand.

**bear_field, both sizes.** The hunter has walked into the snow, still dragging the spear like a stick. Six bears wander in two clumps ahead. The camp fire now has two pink steaks on the brown table. The field is a wide empty snow sheet between the gate and the trees.

**mid_swing, both sizes.** The hunter stands against a cream bear. A dark shaft and a pale blade cross the bear, with a white crescent slash over the chest. The hunter's body overlaps the struck bear. Three more bears stand in a clump to the right. The strike reads. The fight is a pile.

**bear_hit, both sizes.** The same bear stays cream. Face, ears and fur facets stay visible. An orange spark sits on the chest, with a small white snow puff and chips. The spear is still across the animal. The hit keeps the bear. The hunter still overlaps it.

**meat_drop, both sizes.** This is the official burst still. There is no fountain. Two steaks already sit on the snow: a dark pink slab on the left, overlapping the left bear's head, and a thicker pink slab with a pale rim to the hunter's right. Grey rocks sit on the left. The hunter holds the spear upright. Living bears stand on both sides. The kill payoff is already over.

**bear_death, both sizes.** A cream corpse lies flat on the snow to the right, head in a small puff. The hunter carries a stack of two thick steaks and a `2/5` tag. One steak hangs in the air to the right. Other bears still wander. The death reads as a sink. The burst is gone.

**meat_pickup, both sizes.** Two thick steaks with pale rims fly above the hunter. A stack of three sits on the pack. The tag reads `2/5`. A bear's head overlaps the hunter's left side. The pickup flight reads. The meat reads as steaks.

**full_tag, both sizes.** A tower of five thick steaks with pale rims sits on the pack. A yellow `FULL` tag bobs above. One leftover steak lies on the snow by the hunter's right foot. Bears stand on both sides. The tower sits on the pack.

**stack_5, both sizes.** The same full tower, seen more from the side. Five steaks lean on the wooden pack. `FULL` is readable. The leftover steak is still on the snow at the feet. The hunter holds the spear out like a stick.

**deposit_5, both sizes.** The hunter faces the camera in the drop zone. Four steaks remain on the pack. One steak flies left toward the fire. The tag reads `4/5`. The tray is empty in this frame. Two leftover steaks sit in the field beyond the fence. Bears still wander. The pour starts toward the fire.

**deposit, both sizes.** Capacity 18, tag `9/18`. A tall candy-cane of steaks rises off the pack. Several steaks arc left toward the fire. Other steaks sit on the dirt beside the fire. The tray is hard to see under the flying pieces. The pour is a show. The landing is messy.

**north_forest, both sizes.** The hunter stands among pines at the north edge, spear out as a stick. Three bears stand behind, closer to camera. The hunt can walk into the trees.

**hunter_walk sheets, both sizes.** Twelve frames of the hunter walking north. In every frame the spear is held low and to the left, blade near the snow, like a walking stick. Bears wander ahead. The walk cycle moves the legs. The weapon never reads as a hunting spear.

**hunter_swing sheets, both sizes.** Twelve frames. Windup with the spear raised, strike with the blade across the bear and a white crescent, orange hit spark, follow-through. The stack of four stays on the pack. The strike reads across the sheet. The hunter overlaps the bear on the contact frames.

**bear_death sheets, both sizes.** Twelve frames of a kill. In the first frames, pink steaks sit on the heads and backs of living bears. Later frames show steaks in the air, then on the snow, while the corpse sinks. The burst is a mess of meat on animals.

**stack_18, both sizes.** A tall tower of steaks, still readable as steaks with rims, rises well above the hunter. `FULL` sits over the top. Bears surround the hunter. The hunter looks small under the pile.

**stack_50, both sizes.** An absurdly tall candy-cane of steaks fills the portrait frame. The hunter is tiny at the bottom. `FULL` sits at the top. The camera has pulled back. The tower stays on screen. The hunt around it is hard to read.

**stack_sway sheets, both sizes.** Twelve frames of a tall tower leaning as the hunter moves. The pile stays attached to the pack and lags. Bears wander around the small hunter.

**stack_sway_50 sheets, both sizes.** The 50-piece tower leans and lags. The hunter stays tiny. The tower dominates every frame.

## A hard look at 60 seconds

The smoke bot's first kill is 4.50 s. The 60 s probe's first kill is 4.83 s, first FULL 10.97 s, first deposit 15.53 s. Three trips finish, median 15.52 s, inside the 15 to 30 s trip rule in SPEC 6.2. The minute spends 7.93 s walking out, 39.58 s hunting, 8.45 s walking home, and 1.10 s in the drop zone. Ten kills, 24 swings, 15 deposits. No stuck events. No script errors. The loop runs.

Watching that minute as a stranger:

The opening is readable. Hunter at the gate, fire in camp, bears on the snow. The spear is already a walking stick. The fire is orange blobs. There is no guide arrow; that is later work.

The walk out is a commute with a stick. The walk sheet never lifts the spear into a ready hold.

The strike reads. `mid_swing` and the swing sheet show a windup, a blade across the bear, a white crescent, and a follow-through. The hit keeps the bear. `bear_hit` keeps the cream face and fur. Those two PASS checks are met.

The kill payoff fails. SPEC 6.4 asks for a pop and meat flying out in an arc. SPEC 14 asks for a meat fountain. The official `meat_drop` still shows two steaks already sitting, one against a bear's head. The death sheet shows steaks on bear heads and backs. The burst probe's closest settled steak is 0.41 m from a bear, against `bear_clear` 1.70 m in Config. For 69 sampled frames a steak sat within 1.20 m of a bear. A stranger sees meat stuck to animals, then a late still of leftovers.

Pickup can read. `meat_pickup` shows two thick steaks in the air and a stack of three on the pack. Meat on the stack reads as steaks: thick slabs, red cut, pale rim. That PASS check is met on the carry pictures. The burst pictures do not sell the same meat.

FULL at about 11 s shows a capacity-5 tower of five steaks sitting on the pack. The stack probe puts piece 0 at 0.120 m from the shelf. That PASS check is met. A leftover steak still lies at the hunter's feet. The 60 s probe saw up to 4 loose steaks, and up to 3 while walking home.

The walk home is a short tower of steaks. That part is the best carry picture in the minute.

The capacity-5 pour goes into the fire. `deposit_5` shows a steak leaving the tower toward the fire. The burst-pour probe ends with `fire_raw` 5 and rack pieces beside the fire. That PASS check is met for the first pack. The later `deposit` still of 18 leaves steaks on the dirt.

The minute then repeats: hunt, leftover steaks, FULL, walk, pour. SPEC 6.3 wants first swings at 5 s, stack 5 at 12 s, pour at 20 s. This build is faster: kill 4.5 s, FULL 11 s, deposit 15.5 s. Speed is not the fail. The fail is that the hunt's payoff is messy, the walk is a stick, leftovers litter the snow, and the field still runs to the trees. A stranger can follow the loop. A stranger would not call 60 seconds of it fun to watch. Doubt is enough.

## Ten worst problems

### 1. Steaks sit on bears during the burst

**What.** Kill meat lands on living bears.

**Where.** `bear_death_1080x1920_sheet.png`, `bear_death_1080x2400_sheet.png`, `meat_drop_1080x1920.png`, `meat_drop_1080x2400.png`. Probe `reports/probe/burst_pour.json`. Code: `src/systems/meat_pool.gd` `_clear_bears`, Config `bear_clear` 1.70.

**What I saw.** The death sheet's first frames put pink steaks on bear heads and backs. The official burst still puts the left steak against the left bear's head. The probe's closest settled steak is 0.41 m from a bear. Closest airborne steak is 0.85 m. 69 frames had a steak within 1.20 m of a bear.

**Why a player would care.** The burst is the reward for the kill. Meat stuck to a bear's head looks like a bug, and it hides the animal the player just beat.

### 2. The official burst still misses the fountain

**What.** The meat-drop picture is taken after the fountain has already landed.

**Where.** `meat_drop_1080x1920.png`, `meat_drop_1080x2400.png`. `tools/shots/take_shots.gd` waits for `burst_airborne`, then `steaks_clear_of_bears` and `_burst_beside_hunter` before the grab.

**What I saw.** Two steaks already rest on the snow. No steak is in the air. The corpse is rocks and a standing hunter. SPEC 6.4 and SPEC 14 ask for meat flying out in an arc.

**Why a player would care.** The pop is the beat that should make a kill feel good. If the camera's own burst picture cannot catch it, the live hunt is easy to miss too.

### 3. Leftover steaks litter the hunt and the walk home

**What.** Meat stays on the snow after the pack is full, and some of it stays on the path home.

**Where.** `full_tag_1080x1920.png`, `stack_5_1080x1920.png`, `deposit_5_1080x1920.png`, matching 2400 stills. Probe `leftover_max` 4, `leftover_home_max` 3.

**What I saw.** A thick steak lies by the hunter's feet under a FULL tower. During the capacity-5 pour, two more steaks sit in the field beyond the fence. SPEC 6.5 allows leftovers when full. The pictures still read as litter.

**Why a player would care.** The stack is supposed to be the inventory in the world. Steaks left at the feet and on the road make the hunt look unfinished, and they pull the eye off the tower.

### 4. The spear is a walking stick for most of the minute

**What.** Outside the swing, the hunter drags the spear low at the side.

**Where.** `first_second_1080x1920.png`, `bear_field_1080x1920.png`, `hunter_walk_1080x1920_sheet.png`, `stack_5_1080x1920.png`, `north_forest_1080x1920.png`, matching 2400 stills and sheets.

**What I saw.** In every walk-sheet frame the shaft points down and left, blade near the snow. The opening still and the field still show the same hold. Only the swing raises it.

**Why a player would care.** The player looks at this hunter for the whole minute. A stick at the hip makes the walk look unarmed, so the later strike has to work harder to sell the hunt.

### 5. The hunter overlaps the struck bear

**What.** Contact happens with the hunter's body inside the bear.

**Where.** `mid_swing_1080x1920.png`, `bear_hit_1080x1920.png`, `hunter_swing_1080x1920_sheet.png`, `meat_pickup_1080x1920.png`, matching 2400 stills.

**What I saw.** On the strike and the hit, the blue hunter stands in the cream bear's flank. On pickup, a bear's head covers the hunter's left side. Config `start_range` is 2.70 m and `approach_stop` is 2.20 m, yet the pictures still pile bodies together.

**Why a player would care.** The strike is the most repeated action in the game. If the hunter and the bear occupy the same patch of snow, the blade, the flash and the animal fight for the same pixels.

### 6. The hunt still runs to the treeline of a stretched field

**What.** Field A is deeper and farther north than SPEC 7, and the north still puts the hunter in the pines.

**Where.** `north_forest_1080x1920.png`, `north_forest_1080x2400.png`, `bear_field_1080x1920.png`. Config `field_a_min_z` -26, `field_a_max_z` -13. SPEC 7 Field A is z -8 to -17. Probe kill z median -20.96. `DECISIONS.md` 2027-01-02.

**What I saw.** The north still is pines, trunks and bears, with the hunter among the trees. The field still is a long empty snow sheet. Median kill z -20.96 sits past the SPEC south edge of -17 and well toward the stretched north edge of -26.

**Why a player would care.** SPEC 7 puts Field A close so the first hunt is a short walk. A hunt that ends in the trees feels like a commute, and the empty snow between kills is dull.

### 7. The campfire is unshaded orange blobs

**What.** The stand-in fire does not read as a fire with logs, stones and a pan.

**Where.** `first_second_1080x1920.png`, `deposit_5_1080x1920.png`, `deposit_1080x1920.png`, matching 2400 stills. SPEC 12.2: the fire has logs, stones and a pan.

**What I saw.** Two flat orange shapes sit on a brown box, inside a ring of grey rocks. A brown table stands to the left. There are no logs, no pan, and no readable flame volume. Cooking is later work. The pour still has to land in something that looks like a fire.

**Why a player would care.** The first trip ends at this fire. If the destination is two orange blobs, the pour has nowhere convincing to go, even when the steaks do arrive.

### 8. Combat numbers sit far from SPEC 8.3, and the swing waits on meat

**What.** Reach, pop and flight were stretched, and a swing holds while nearby meat can still fit.

**Where.** `src/autoload/Config.gd` `COMBAT` and `CARRY`. `src/systems/player_combat.gd` `_meat_waiting`. SPEC 8.3: swing every 0.5 s, start within 2.4 m, hit within 2.2 m, pop 2.5 to 4 m/s up, flight 0.22 s.

**What I saw.** Config uses swing 0.62 s, start range 2.70 m, hit radius 3.30 m, pop 9.4 to 10.2 m/s, flight 0.62 s. `_meat_waiting` blocks a new swing while steaks are flying or settled within 1.7 m. The 60 s probe recorded 24 swings for 10 kills. The pictures show pauses between strikes while meat is collected.

**Why a player would care.** Hunting should feel like a steady beat of swings. A stretched reach plus a wait on meat makes the fight hitch, and the burst that follows is a high toss rather than the SPEC pop.

### 9. The capacity-18 pour leaves steaks on the dirt

**What.** A later pour arcs toward the fire, then steaks rest on the camp dirt beside an empty-looking tray.

**Where.** `deposit_1080x1920.png`, `deposit_1080x2400.png`. Crop of the tray area from the 1920 still.

**What I saw.** Tag `9/18`. Steaks arc left from the tall tower. Two steaks sit on the brown dirt. The tray is not clearly holding the landed pieces. The capacity-5 pour does reach the fire: the burst-pour probe ends with 5 raw pieces on the rack. The 18-stack pour picture does not show that landing.

**Why a player would care.** Pouring is half the carry loop. If a taller stack dumps steaks on the dirt, the fire stops looking like the place the meat belongs.

### 10. The 50-piece tower swallows the portrait frame

**What.** The tallest stack pulls the camera back until the hunter is tiny and the hunt is a strip at the bottom.

**Where.** `stack_50_1080x1920.png`, `stack_50_1080x2400.png`, `stack_sway_50_1080x1920_sheet.png`, `stack_sway_50_1080x2400_sheet.png`. Config `look_lift` 2.60, `stack_zoom` 0.55.

**What I saw.** A candy-cane of steaks fills the frame from near the top to the hunter's pack. `FULL` sits at the top. The hunter is a small blue figure. Bears are small shapes around the feet. SPEC 6.5 wants 50 to look absurdly tall and stay on screen. The tower does stay on screen. The hunt around it disappears.

**Why a player would care.** Capacity 50 is later than the first minute, but the same camera lift starts as the stack grows. If the tower becomes the whole picture, walking and hitting become hard to watch.

## What this review did not fail for

Sound cannot be heard in this session. There is no phone, so touch, heat and a real portrait hold were not checked. Later features (cooking, customers, cash, pads, the guide arrow, the pulsing hand) were left out of the verdict. The fail is the 60 seconds of hunting and carrying as they look now.

VERDICT: FAIL
