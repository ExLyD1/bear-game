# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `98850e3` (`wip(core): strike across the bear and clear the boots [F3.5]`) on branch `cursor/bear-camp-complete-ea8f`. Workspace HEAD at review time was `98850e38ba568e1447628777093c5aed1dc6e9e1`. Scope: 60 seconds of hunting and carrying. World, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and the stand-in fire. Cooking, customers, cash, pads, workers, the green guide arrow and the pulsing joystick hand are later features and were left out. Sound was not judged: this machine has no audio device, and the live run fell back to a dummy driver. There is no phone. Those two gaps are stated here and are not the reason for the verdict.

I opened and looked at every PNG. The loop now completes: the hunter walks out, bears die, steaks land, a capacity-5 tower sits on the pack, FULL is readable, and meat reaches the fire. The 60 seconds are still dull to watch. Live play is a short, repeating commute: the pack fills in about 8 seconds, the hunter walks home with a plank spear, leftover steaks sit in the snow, and the fight is a cream clump around a brown stick. The official stills catch cleaner beats than the live frames. Doubt is enough. This core fails the kill point in SPEC 17.

## What I reviewed and the evidence

`git rev-parse HEAD` printed `98850e38ba568e1447628777093c5aed1dc6e9e1`. `git log -1 --oneline` printed `98850e3 wip(core): strike across the bear and clear the boots [F3.5]`. The branch is `cursor/bear-camp-complete-ea8f`.

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400). Filenames were ignored. The 2400 stills show the same hunt, stack, pour and fire as the 1920 stills, with more sky and dirt. I read `reports/shots/stats.json` and `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `tools/shots/take_shots.gd` and `DECISIONS.md`.

Commands I ran myself, after `. /workspace/.toolchain/env.sh`:

- `godot --headless --path /workspace --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

bot start mode=smoke seed=1 minutes=3.00
bot wrote res://reports/bot/smoke.json
```

The file reports `first_kill_s` 3.08333333333333, `trip_median_s` 13.4666666666659, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180.000000000035, `node_count` 589, `slowest_frame_ms` 16.6666666666667. `first_purchase_s` is 9999.0 because pads are a later phase.

- Windowed live capture, because headless cannot draw:

```
xvfb-run -a -s "-screen 0 1280x2600x24" godot --path /workspace --windowed --resolution 1080x1920 --fixed-fps 60 --rendering-method mobile --rendering-driver vulkan -s reports/probe/live_60s.gd
```

The probe in `reports/probe/live_60s.gd` drives the hunt like the bot: flank stand, magnet pickup, walk home, pour. It saved a frame every 2 s plus burst, FULL and pour, and logged carried, loose meat, z and kills to `reports/probe/live_60s.txt`. Output ended with `kills=13 first_kill=3.08 shots=31`. The run used llvmpipe and printed `WARNING: All audio drivers failed, falling back to the dummy driver.` I opened and looked at every saved live frame.

`stats.json` for the official stills: `clipped` is 0.0 or 0.00001, `dark` is 0.0 on every file. Colour counts sit between 87 (`north_forest_1080x1920.png`) and 287 (`stack_sway_50_1080x1920_sheet.png`). Those numbers do not describe the hunt.

## What the 60 seconds actually look like

Live log, seed of the opening scene, capacity 5:

| t | carried | loose | z | kills | what the frame shows |
|---|---|---|---|---|---|
| 0.02 | 0 | 0 | -4.40 | 0 | Dim opening. Hunter at the gate, grey bears in the field, blob fire, joystick ring. |
| 2.02 | 0 | 0 | -10.19 | 0 | Hunter among cream bears. Spear is a dark stick. |
| 3.27 | 0 | 2 | -10.27 | 1 | First kill. Orange burst, steaks in the air, hunter overlapping the dying bear. |
| 4.02 | 2 | 0 | -10.42 | 1 | 2/5 already on the back. No flying steak in the frame. |
| 6.02 | 2 | 0 | -10.43 | 1 | Spear laid through a bear. Orange sparks on the flank. |
| 7.98 | 5 | 1 | -11.00 | 3 | FULL. Five steaks. Bears around the hunter. |
| 10.00 | 5 | 1 | -3.27 | 3 | FULL walk home. Tower readable. Leftover steak in the field. |
| 10.43 | 4 | 1 | -1.35 | 3 | Pour probe fired. Frame still shows FULL and a full stack. No steak in flight. |
| 12.00 | 0 | 1 | -5.86 | 3 | Empty pack. Walking out. Leftover steak on the snow. |
| 14.00–18.00 | 0 | 1 | -13 to -20 | 3 | Empty walk north. Spear as a plank. Leftover steak ignored. |
| 20.00 | 2 | 3 | -20.16 | 5 | Second fill starts at the north pines. Three steaks on the snow. |
| 22.00 | 5 | 2 | -19.35 | 6 | FULL again. Two leftover steaks. |
| 26.02 | 5 | 2 | -1.58 | 6 | FULL at camp. Two steaks on the rack. Leftovers still in the field. |
| 28.02–30.02 | 0 | 2 | -7 to -15 | 6 | Empty walk out past leftover steaks. |
| 36.02 | 5 | 1 | -10.02 | 8 | FULL walk home. One leftover steak. |
| 38.02 | 5 | 1 | -1.68 | 8 | FULL at camp. A steak is in the air toward the fire. |
| 42.02 | 0 | 3 | -13.61 | 9 | Hunter buried in cream bears. Orange sparks. Steaks on the snow. |
| 50.02 | 1 | 0 | -1.24 | 10 | Mid-pour. 1/5. Steaks flying left toward the fire. |
| 54.02 | 0 | 2 | -12.33 | 11 | Spear through a bear. Steaks in the air. |
| 60.02 | 5 | 1 | -13.25 | 13 | FULL again. Leftover steak. Same beat as t=8 and t=22. |

Five fills in one minute. The pack is full at 8 s, 22 s, 36 s, 46 s and 60 s. SPEC 6.2 asks for a 15 to 30 second trip. The smoke median is 13.47 s. SPEC 6.3 wants FULL at 12 s and the pour at 20 s. This loop is faster and flatter than that first-minute beat, and nothing in the minute changes.

## Official stills, looked at

- `first_second_1080x1920.png` and `2400.png`: hunter from behind at the open gate, spear held out, three or more cream bears in the field. Camp is a brown slab. The fire is two unshaded orange cylinders on crossed logs and grey stones. No pan. Joystick ring fills the lower third.
- `mid_swing_1080x1920.png` and `2400.png`: hunter among a pack. The spear is a brown shaft across a pale bear that overlaps the hunter. The strike does not separate from the crowd.
- `bear_hit_1080x1920.png` and `2400.png`: the struck bear is washed pale. A small orange mark sits on the back. The animal loses its cream read.
- `meat_drop_1080x1920.png` and `2400.png`: two steaks in the air beside the hunter, orange burst on the dying bear, other bears crowding. The fountain reads, and the kill is still a clump.
- `bear_death_1080x1920.png` and `2400.png`: two steaks on the snow beside the hunter. The corpse is mostly gone. Nearby bears fill the frame. The sink is hard to find.
- `meat_pickup_1080x1920.png` and `2400.png`: 1/5 on the back. One steak floats beside a bear. The flight to the pack is a small slab, easy to miss.
- `hunter_walk` sheets, both sizes: eight frames of nearly the same rear pose, spear held as a plank, little stride change, then combat starts. The walk cycle barely moves.
- `hunter_swing` sheets, both sizes: the spear does travel, a slash crescent appears, a bear flashes. The hunter still overlaps the pack. 2/5 stays on the back through the swing.
- `full_tag` and `stack_5`, both sizes: FULL is readable. Five steaks sit on the pack. Bears stand close. The hunter is findable.
- `deposit_5`, both sizes: 2/5, steaks in the air around the hunter and the fence, leftover steak in the field, blob fire, two steaks already on the rack.
- `bear_field`, both sizes: hunter in camp facing north, four bears and a pile of white snowballs in the field, blob fire, rack of steaks.
- `north_forest`, both sizes: hunter from behind, spear as a plank, pines, two bears at the left edge. Empty snow.
- `stack_18`, both sizes: a tall leaning tower, FULL, hunter small at the base, blob fire, bears in the field.
- `stack_50`, both sizes: a meat chimney to the top of the frame. The hunter is a small blue figure at the bottom. FULL sits on the top steak. SPEC 12.1 asks that the player be the first thing the eye finds.
- `deposit`, both sizes: 12/18, steaks arcing left toward the fire, leftover steaks in the field, blob fire.
- `bear_death` sheets: the body sinks, steaks appear, nearby bears overlap the kill. The death is visible and crowded.
- `stack_sway` and `stack_sway_50` sheets: the tower leans as the hunter walks. Sway exists. On the 50 sheets the hunter stays tiny under the chimney.

`take_shots.gd` waits for a blade across a cream bear, a clear burst, a readable pickup flight, and a steak near the fire. Those gates photograph better moments than the live 2-second frames. The kill point is the live minute.

## Ten worst problems

1. **The swing is a stick poke in a crowd.** SPEC 12.2: the swing must read as a windup, a fast strike and a follow-through, and it is seen ten thousand times. Live `tick_01`, `tick_03`, `tick_09`, `tick_21` and `tick_27` show a brown shaft laid through cream fur or pointing at empty snow. Official `mid_swing` stills show the same shaft across a pale bear that overlaps the hunter. `hunter_swing` sheets have some travel, and live play still reads as a plank. `player_combat.gd` starts a swing at 3.75 m and hits to 4.00 m. SPEC 8.3 says starts within 2.4 m and hits within 2.2 m. The longer reach lets the hunter poke from a stand-off, and the spear still disappears into the pack.

2. **Bears overlap the hunter, so the fight is a cream clump.** SPEC 12.1: the player must be the first thing the eye finds. Live `tick_01`, `burst_03.27`, `tick_21` and official `mid_swing` put four to six bears on the hunter. `BEARS.player_gap` is 3.55 m and `approach_stop` is 3.15 m, yet the live frames still merge coats and fur. The blue parka is often the only readable shape, and even that is half hidden. A stranger looking at `tick_21` cannot tell which bear is being hit.

3. **The hit flash washes the bear, and the impact is a few orange dots.** SPEC 6.4 asks for a flinch, a white flash, a small push and a tiny snow burst. Official `bear_hit` stills turn the struck bear pale. Live `tick_09` shows a white bear on the left and orange sparks. `bear.gd` overlays a white material at `flash_alpha` 0.32 with emission 0.22. On cream fur that overlay erases the animal. The sparks in `FEEDBACK` are small. The hit does not land as a punch.

4. **Death and the meat burst are a muddy overlap, and the fountain is staged beside the hunter.** SPEC 6.4: death clip, a pop, meat flies out in an arc, the body sinks in 0.8 s. Live `burst_03.27` shows the hunter, the dying bear, orange burst and steaks in one patch. Official `meat_drop` is the same clump. Official `bear_death` stills lose the corpse and leave two steaks on the snow. `meat_pool.gd` starts the fountain beside the hunter toward the camera (`burst_off` 1.55, `burst_cam` 0.58) and lands steaks beside the hunter (`land_beside` 1.18), not out of the corpse. The burst is a camera trick. The death sheet shows a sink, and live play still photographs a crowd.

5. **The pickup flight barely shows in live play.** SPEC 6.5: meat flies to the player when within 1.6 m. Live `tick_02` at 4.02 s already shows 2/5 on the back and no steak in the air. Official `meat_pickup` shows 1/5 and one steak floating beside a bear. `CARRY.flight` is 0.22 s. The official shot tool waits for `readable_flight()`. The live minute does not hold that beat. The count jumps. The reward of the kill is easy to miss.

6. **The walk is wooden, and the spear is a walking stick.** SPEC 16.3 asks to check the walk cycle on a 12-frame sheet. `hunter_walk` sheets keep nearly the same rear pose across the walk frames. Live `tick_07`, `tick_08`, `tick_14`, `tick_20` and `tick_26` show the hunter from behind with the spear held horizontally like a plank. Empty walks fill a large share of the minute: after each pour the hunter walks north with empty hands (`tick_06` through `tick_09`, `tick_14`, `tick_15`, `tick_26`). Those seconds have no hunt and no carry.

7. **The trip is too short, and the same beat repeats five times.** SPEC 6.2: one trip takes 15 to 30 seconds. Smoke `trip_median_s` is 13.47 s. Live FULL lands at 7.98 s, then again at 22 s, 36 s, 46 s and 60 s. Three kills of two steaks fill a pack of five, with one leftover. `player_combat.gd` refuses a kill that would spill more than one steak, so the fill is a short, tidy loop. SPEC 6.3 wants FULL at 12 s and the pour at 20 s. This minute is faster than that, and every trip looks like the last. `DECISIONS.md` records repeated field moves to chase the trip length. The median is still under 15 s. Cash is a later phase. The hunt and carry themselves already feel short.

8. **Leftover steaks litter the field while a full hunter walks past.** SPEC 6.5 lets leftovers stay 60 s. Live `loose` stays 1 to 3 for most of the minute. Frames at 12 s, 14 s, 16 s, 22 s, 26 s, 28 s, 30 s, 36 s and 60 s show steaks sitting in the snow. `COMBAT.rest_when_full` stops new swings, and a full pack cannot pick up, so the hunter walks past meat. `CARRY.foot_clear` is 3.40 m, and leftovers still sit in view on the walk home (`tick_11`, `tick_12`, `tick_18`, `tick_30`). The field looks like a scavenger yard between trips.

9. **The fire is a placeholder, so carrying has a weak destination.** SPEC 12.2: the fire has logs, stones and a pan. Every camp frame, official and live, shows two unshaded orange cylinders on crossed logs and grey stones. There is no pan. `fire.gd` builds those cylinders in code (`CylinderMesh`, radius from `flame_radius` 0.08). `DECISIONS.md` says the pan was left out until cooking. Phase 3 ends at the pour. The pour lands beside a blob. The first-second stills and live `tick_00` open on that same blob in a brown yard.

10. **The pour is easy to miss, and a 50-piece tower swallows the hunter.** Live `pour_10.43` fired when carried dropped from 5 to 4, and the frame still shows FULL and a full stack, with no steak in flight. Live `tick_13` at 26 s still shows FULL at camp. Live `tick_25` and `tick_19` do show steaks flying toward the fire, so the pour can read, and the first live pour beat did not. Official `deposit_5` shows steaks in the air around the hunter, 2/5, a leftover in the field, and the blob fire. Official `stack_50` stills put the hunter as a small blue figure under a meat chimney. SPEC 6.5 wants 50 absurdly tall and on screen. SPEC 12.1 wants the player first. The 60-second loop uses capacity 5, and the official carry shots already show the later tower hiding the hunter. `CAMERA.look_lift` is 4.55 m for that tower.

## What already works, only where it matters

The loop runs without getting stuck. Smoke reports `stuck_events` 0 and `script_errors` 0. Live play kills 13 bears in 60 s, fills the pack, shows FULL, walks home and puts meat on the fire. The capacity-5 tower is visible on the pack. FULL is readable. Those facts keep the minute from being broken. They do not make it fun to watch.

## Gaps

Sound cannot be checked on this machine. The live run used the dummy audio driver. There is no phone, so thumb feel, real portrait brightness and a real GPU were not judged. Those gaps are not the reason for the verdict. Later features named in the brief were left out of scope.

## Verdict

Hunting and carrying work. Watching them for 60 seconds is a short, repeating commute through a cream clump, a plank spear, leftover steaks and a blob fire. SPEC 17 says nothing later repairs a dull core. Doubt is enough.

VERDICT: FAIL
