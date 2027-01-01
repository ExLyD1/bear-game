# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `49ac7d7` (`wip(core): closer field, pack hits, stocked tray [F3.5]`). Scope: world, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and fire. Cooking customers, cash, pads, workers and later phases were left out. Full cooking with a cooked rack is F4.1 and is not in this build. The previous file at this path was treated as history only.

Hunting and carrying are dull to watch. Sixty seconds of play is a jog up an empty snow path, a short fight inside a pile of cream bodies, a walk through leftover steaks, and a jog home. The stand-in fire burn keeps the carry loop alive through six minutes: the fire never fills, deposits never block, and after the first pour the tray stays between 4 and 9 raw pieces. The rack does show stock. The rest of the minute is still a commute with a muddy kill at the far end. I would not hand this core loop to a paying player today.

## What I reviewed and the evidence

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400) and read `reports/shots/stats.json`. I read `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/bear_field.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `src/ui/camera_rig.gd`, `scenes/player/player.gd`, `tools/blender/make_fire.py`, `tools/blender/make_hunter.py`, `tools/shots/take_shots.gd` and `tools/bot/run_bot.gd`.

Commands I ran myself:

- `godot --headless --path . --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output: `bot start mode=smoke seed=1 minutes=3.00` then `bot wrote res://reports/bot/smoke.json`. The file matches the committed report: `first_kill_s` 4.27, `trip_median_s` 13.18, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180, `node_count` 663.
- Extra probes under `/tmp/critic-core-f35c/` only: a 60 s loop, a 180 s loop, a 360 s loop, a geometry dump, and windowed live frames of 60 s and 180 s of play. I opened those live frames across the first minute and the longer session, including the walk out, the first kill, each FULL return, the wiped field at t 20, and the stocked tray.

SPEC 17 asks for a hard look at 60 seconds of play, and says nothing later repairs a dull core. The 60 s loop is that look. The 3-minute smoke run is the gate's look. The 6-minute run is what a paying player who keeps hunting actually hits. The stand-in burn (`Config.gd:314-315`, `fire.gd:101-113`) keeps `blocked_full_fire_s` at 0.0 and `empty_after_stock_s` at 0.0 across 60 s, 180 s and 360 s. After t 14, `raw` stays between 4 and 9. The loop does not stall. The rack shows stock. The rest of this review is about whether hunting and carrying are fun to watch.

## 1. A large share of each trip is empty walking, and the trip is shorter than the SPEC floor

- **Where:** `src/autoload/Config.gd:51-52, 62-65`; `src/systems/bear.gd:114-121`; `src/systems/player_combat.gd:124-128`; `tools/bot/run_bot.gd:347-356`; SPEC.md:284.
- **Evidence:** Field A runs from z -26 to z -16. Camp sits at z -5 to 6. The hunter starts at z -3 and walks about 13 m of open snow before a swing is legal. Bears stay in the field and do not meet the hunter on the path. In the 60 s loop, `path_share` was 0.392, `camp_share` 0.181, `field_share` 0.427, `swing_share` 0.247. The 180 s loop spent 44.0% of frames on that path. The 360 s loop spent 44.7%. `reports/bot/smoke.json` reports `trip_median_s` 13.18. The 60 s, 180 s and 360 s probes measured trip medians of 14.02 s, 13.18 s and 12.87 s. SPEC 6.2 says one trip takes 15 to 30 seconds for the whole game. Of 29 trips in six minutes, 28 were under 15 s. Live frames `t000.02` through `t003.02`, `t009.00` through `t012.00`, `t014.00` through `t017.00`, `t023.02` through `t026.02`, `t033.52` through `t036.02`, and `t048.02` through `t053.02` are walks on blank snow. `bear_field_1080x1920.png` and `hunter_walk_1080x1920_sheet.png` are the same empty corridor. Fight z now sits inside the field (median -17.96 in the first minute). The commute remains.
- **Why it matters:** SPEC 17 says to look hard at 60 seconds. Nearly two fifths of that minute is walking on blank snow with nothing to do. A player watching this sees a commute with a short fight at the far end. A trip that keeps shrinking under the 15 s floor makes the loop feel like a shuttle, not a hunt.

## 2. The hit and death moment is a muddy clump

- **Where:** `src/autoload/Config.gd:162, 184`; `src/systems/bear.gd:110-124, 153-168`; `src/systems/player_combat.gd:82-103`; `tools/shots/take_shots.gd:79-88`; SPEC.md:308, 594, 621.
- **Evidence:** `approach_stop` is 1.90 m. `_fight_goal` fans the pack around the hunter at that stop. `hunter_swing_1080x1920_sheet.png` shows a readable windup and strike when the pack is still a step away. `mid_swing_1080x1920.png` still keeps the hunter's coat visible, but three cream bodies already close on the spear. `bear_hit_1080x1920.png` and `bear_hit_1080x2400.png` put the coat, three bodies, the spear and the health pips in one pile. `bear_death_1080x1920.png` and `bear_death_1080x2400.png` add steaks, sparks and two white rings on the same pile. `bear_death_1080x1920_sheet.png` and `bear_death_1080x2400_sheet.png` keep that clump through the first half of the second: steaks fly through the hunter, the fallen bear is hard to tell from the neighbour, and the coat only reappears after the bodies sink. Live `t004.02_z-16.2_c0_r0_l6_m0.png` sandwiches the hunter among three bears with the spear across the bodies. Live `t005.02_z-17.0_c0_r0_l3_m6.png` pops steaks above that same pile. Live `t018.00_z-16.2_c0_r4_l6_m1.png` crowds six bears onto the hunter. Live `t059.52_z-19.6_c4_r5_l2_m12.png` is the same pile again at the end of the minute, now with leftover steaks on the snow.
- **Why it matters:** SPEC 12.2 puts the most effort on the swing, the hit and the death, and SPEC 14 asks for a readable pop and a meat fountain. The reward moment is the muddiest frame in the loop. A stranger cannot tell which bear died, whether the spear connected, or where the meat went.

## 3. Loose meat litters the field and the path for the whole session

- **Where:** `src/autoload/Config.gd:120, 198, 242`; `src/systems/player_combat.gd:78-79`; `src/systems/meat_pool.gd:107-125, 181-207`; SPEC.md:319, 323.
- **Evidence:** A polar bear drops 2 steaks. A pack of 3 drops 6. Starter capacity is 5. `rest_when_full` stops new swings once the stack is full, so the hunter leaves with meat still on the snow. At the first FULL, every probe recorded `leftover_after_full` 1, which is the loose count on that frame. Pieces stay for 60 s. The 60 s loop peaked at 12 loose steaks. The 180 s loop peaked at 22. The 360 s loop peaked at 24. Live `t006.02_z-18.6_c0_r0_l3_m6.png` shows six steaks around a hunter whose stack is still 0/5. Live `t020.00_z-19.8_c1_r4_l0_m12.png` shows twelve steaks on a field of sinking bodies. Live `t048.02_z-19.1_c5_r4_l2_m8.png` and `t054.02_z-6.3_c0_r8_l6_m8.png` show the same litter on the walk home. Live `t086.02_z-19.6_c3_r4_l2_m20.png` shows about twenty steaks still on the snow. `full_tag_1080x1920.png` and `stack_5_1080x1920.png` show leftover steaks around a FULL hunter. The t 180 sample still held 22 loose pieces.
- **Why it matters:** SPEC 6.5 says meat left behind stays for 60 s, and when full the leftover stays on the ground. That rule is working. The picture it makes is a snowfield that never looks hunted clean. A paying player walking home FULL sees steaks they cannot pick up, then walks back into the same litter.

## 4. The field hits zero living bears, then stays under two for 3.02 s

- **Where:** `src/systems/bear_field.gd:46-51, 173-188`; `src/autoload/Config.gd:135-136`; SPEC.md:311.
- **Evidence:** SPEC 6.4 says a field never holds fewer than two living bears for longer than 3 s. `_step_floor` waits 0.35 s when `living_count()` is 0, and waits `min_living_grace` 3.0 s when living is 1. The 60 s probe measured `min_living` 0, `max_living_zero_s` 0.35 and `max_low_living_s` 2.28. The 180 s and 360 s probes measured `max_low_living_s` 3.02, just over the 3 s floor. Live `t020.00_z-19.8_c1_r4_l0_m12.png` shows the hunter at 1/5 among three sinking bodies, twelve steaks, and no standing bear. The sample at t 20.0 records all six bears `alive: false`. At t 85.02 the 180 s session hits living 0 again, with 21 loose steaks.
- **Why it matters:** After a pack dies the hunt stops. The player is left picking through corpses on an empty field until the floor respawn fires. That is a stall in the middle of the loop SPEC 17 asks us to watch.

## 5. Pickup waits until the hunter walks into the corpse pile

- **Where:** `src/autoload/Config.gd:243, 290, 295`; `src/systems/meat_pool.gd:107-125, 181-207`; SPEC.md:319.
- **Evidence:** SPEC 6.5 says meat flies to the player when within 1.6 m. `magnet` is 1.6 m. `land_near` is 1.85 m past the corpse, away from the hunter, and `land_side` is 1.55 m. Meat therefore lands farther from the kill than the magnet can reach from the hunter's fight spot. Live `t005.02` shows six steaks on the snow with carry still 0. Live `t006.02` shows the hunter standing among those steaks, still at 0/5. Carry only reaches 2/5 at t 6.52, after the hunter has walked onto the pile. `meat_pickup_1080x1920.png` shows the same: the hunter is on top of the steaks, one piece is in the air, and two more sit out of reach to the left. `meat_drop_1080x1920.png` lands the burst around the fight, not on open snow the hunter can collect from a step away.
- **Why it matters:** The advertised beat is "meat flies to your back." What the first kill actually shows is a pause, then a trample through the corpses. The magnet and the landing offset fight each other, so the reward does not arrive when the kill happens.

## 6. The hunter walk cycle barely reads from the game camera

- **Where:** `src/autoload/Config.gd:32-33`; `scenes/player/player.gd:143-161`; `tools/blender/make_hunter.py:167-177`.
- **Evidence:** The camera sits at 50 degrees below the horizon. `hunter_walk_1080x1920_sheet.png` and `hunter_walk_1080x2400_sheet.png` show twelve frames of the same rear view: blue hood, brown pack, spear on the left. The legs are a small dark pair under the coat. Stride change from frame to frame is hard to see. Footprints and the moving path are the motion cue. Live walk frames `t002.02`, `t016.00` and `t054.02` read the same way: a token sliding up a pale path. The run clip does play (`player.gd:158-160`), and `make_hunter.py` does key a stride. From this camera the stride does not sell a walk.
- **Why it matters:** Walking is the only verb, and problem 1 already spends 39 to 45 percent of the session on it. If the walk itself looks like a slide, the commute has no craft to watch.

## 7. The starter five-piece stack barely sways

- **Where:** `src/systems/carry.gd:181-197`; `src/autoload/Config.gd:271-273, 287`; SPEC.md:320.
- **Evidence:** SPEC 6.5 says the stack is the star: it sways, leans back when you run, and wobbles when you stop. Starter capacity is 5. `stack_5_1080x1920.png` shows a short upright column. Live run-home frames `t010.00`, `t010.50`, `t011.00`, `t011.50`, `t012.00` and `t012.50` keep those five steaks in a nearly vertical tower over the pack, with only a slight lean. `stack_lean` is 0.14, `stack_spring` is 60.0 and `stack_damp` is 2.3, so the lean target is small and the spring is stiff. `stack_sway_1080x1920_sheet.png` is staged at 18 pieces and does show a lean. `stack_sway_50_1080x1920_sheet.png` is a tall column whose frame-to-frame wobble is small. There is no starter-capacity sway sheet.
- **Why it matters:** Phase 3's job is the swaying tower. A paying player in the first minutes never sees the 18- or 50-piece stacks in the staged shots. The stack they actually carry is a short rigid pile. The star of the game is missing from the loop they play.

## 8. The opening second is a brown yard with distant bears

- **Where:** `src/autoload/Config.gd:51`; `tools/shots/take_shots.gd:73-75`; SPEC.md:289, 564.
- **Evidence:** `first_second_1080x1920.png` and `first_second_1080x2400.png` put the hunter at the north gate. The lower half of the frame is empty trodden earth and the drop-zone ring. Six bears sit as small cream shapes at the top of the snow. Live `t000.02_z-3.0_c0_r0_l6_m0.png` is the same framing, with the tray empty. SPEC 6.3 asks for three bears in view at 0 s. They are in view. They are not the thing the eye lands on after the hunter. The green guide arrow is F9.4 and is not required for this review. The empty yard still is.
- **Why it matters:** The first second is the bait-ad frame. A stranger sees a hunter standing in a dirt lot, then has to walk three seconds before the hunt starts. That opening does not sell hunting.

## 9. The deposit pour is a messy hop, even though the tray now shows stock

- **Where:** `src/systems/deposit.gd:102-114`; `src/systems/fire.gd:89-97, 131-145`; `src/autoload/Config.gd:309-315`; `tools/blender/make_fire.py:39`.
- **Evidence:** The stand-in burn does its job. After the first pour, live frames `t013.50`, `t014.00`, `t026.02`, `t028.02`, `t036.02` and `t054.02` show steaks on the wooden tray. Probe samples after t 14 keep `raw` between 4 and 9. Sample rack pieces sit at x -3.56, -3.30 and -3.04, z -2.40, which is on the tray whose fire mesh starts near x -3.78. The pour itself is still messy. Live `t013.00_z-1.3_c3_r1_l6_m1.png` shows one steak over the hunter's hood, one in the air left of the tray, and one already on the board. `deposit_5_1080x1920.png` shows a steak in flight over the hunter, a short pile on the tray, and leftover steaks still in the field. `deposit.gd:113` bows each piece 1.15 m left so it misses the flame. The hop in `_place` then stacks pieces in three columns with `rack_gap` 0.16 m, so a 9-piece tray reads as overlapping slabs, not as a countable stock. `deposit_1080x1920.png` is a staged 18-piece pour: steaks arc over the hunter and the tray already holds a pile.
- **Why it matters:** SPEC 6.1 rule 2 says the rack is the stock. The tray now holds stock between trips, which the previous empty-rack failure did not. A player can see that meat is there. They cannot count it, and the pour still throws steaks across the hunter's head. The loop stays alive. The stock display is still a pile.

## 10. More than a third of swings still hit one bear, after a 0.4 s pack wait

- **Where:** `src/systems/player_combat.gd:55-59, 82-103, 106-121`; `src/autoload/Config.gd:194-201`; SPEC.md:31.
- **Evidence:** Pack hits are better than a 1-on-1 poke. The 60 s histogram was 11 singles, 10 doubles, 6 triples, 2 quads. Average bears per swing: 1.97. The 180 s average was 2.00. The 360 s average was 1.97. Singles were still 37.9%, 37.5% and 34.2% of swings. `_pack_still_closing` holds the first swing for up to 0.40 s when a nearby packmate is still outside `hit_radius`. `pack_wait_share` was 0.33% of the first minute and 5.4% of three minutes. Live `t003.52` and `t004.02` sit on the field lip before the first swing. Live `t018.00` shows six bears around the hunter, which is the case the area attack is supposed to clear, and the fight still takes the rest of that trip.
- **Why it matters:** The owner's loop is an automatic area attack. The first minute now often hits two or three bears, which is the right shape. One swing in three still lands on a single body, and the hunter can stand in range while the pack closes. That leftover single-target beat is still visible in the kill point minute.

## What is working

The smoke bot finishes 180 s with no stuck events and no script errors. First kill is 4.27 s. The hunter fills to 5, shows FULL, walks home, and pours. The stand-in fire keeps 4 to 9 raw pieces on the tray after the first deposit, never fills, and never blocks a pour through six minutes. Pack swings often hit two to four bears. Those pieces keep the loop running. They do not make hunting and carrying fun to watch.

VERDICT: FAIL
