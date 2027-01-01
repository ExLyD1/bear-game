# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `8f2df66`. Scope: world, hunter, bears, meat, carry, drop zone and fire. Cooking, customers, cash and pads were not judged.

Hunting and carrying are not fun to watch. The opening minute is a commute to a fight that happens south of the field. The kill frame is a pile of oversized steaks. The north-facing swing, the view the camera actually uses, hides the spear. After eight trips the fire holds 40 raw pieces and the drop zone stops taking meat, so carrying home stops working.

## Evidence used

- All stills and contact sheets in `reports/shots/`, `reports/shots/stats.json`, and `reports/bot/smoke.json`.
- I reran the smoke bot to `/tmp/critic-core/smoke.json`. It reproduced `first_kill_s` 5.083, `trip_median_s` 12.933, 0 stuck events and 0 errors.
- Own probes under `/tmp/critic-core/`: `probe.gd` (3-minute live runs with and without emptying the fire, a stand-still hold run, and isolated lab checks), `rhythm.gd` (60 s opening), `west_swing.gd` (west, east and north swing frames at 540x960). Pixel measures used Pillow on the 1080x1920 shots and sheets.

## 1. The fire fills to 40 and the carry loop stops

- **Where:** `src/systems/fire.gd:1, 83-89`; `src/systems/deposit.gd:44-45`; `src/autoload/Config.gd:297`; `tools/bot/run_bot.gd:310-311`.
- **Evidence:** `fire.gd` holds raw meat until cooking, which is not in this build. `can_accept()` refuses a 41st piece. In a 3-minute live run that left the fire alone, `raw` reached 40 at 110.73 s. The hunter then stood in the drop zone with a full stack of 5 for 69.28 s. Deposits stopped at 40. Kills fell from 35 in the emptied-fire run to 23. The hunter spent 70.8% of that run south of z -15.5. The smoke bot still reports `stuck_events` 0 because standing inside the drop zone resets its progress timer (`run_bot.gd:310-311`). `reports/bot/smoke.json` therefore looks healthy while the loop is dead.
- **Why it matters:** SPEC 6.1 says the player is never punished, and SPEC 6.6 says a full fire leaves the rest on the back. Here the fire never empties, so after about two minutes every later trip ends with a full stack that cannot be poured. A player who keeps hunting is stuck holding meat.

## 2. The hunter never enters the field, and most of each trip is empty walking

- **Where:** `src/autoload/Config.gd:62-65`; `src/systems/bear.gd:114-122`; `DECISIONS.md:118`; `src/autoload/Config.gd:189` (`edge_give` 1.5).
- **Evidence:** Field A is z -32 to -22. Curious bears clamp their approach goal to the field, then `edge_give` lets them stand as far south as z -20.5. In the 60 s rhythm run the hunter fought at z -20.01 to -20.39 and never crossed z -22. `field_share` was 0.0, `path_share` 0.835, `camp_share` 0.165, `swing_share` 0.224. The gap from a trip's last kill to the finished deposit had a median of 6.05 s. Kill-to-kill gaps reached 11.72 s. The 3-minute emptied-fire run spent 55.1% of frames south of z -15.5 and only 18.7% swinging. `first_second_1080x1920.png` and `first_second_1080x2400.png` show a long empty corridor; the herd sits as small tan shapes against the far trees. `bear_field_1080x1920.png` is 87% snow-like pixels, with bear-like pixels at 0.26% of the frame. `hunter_walk_1080x1920_sheet.png` is twelve frames of the same empty path.
- **Why it matters:** SPEC 17 says to look hard at 60 seconds of play, and that nothing later repairs a dull core. The field was moved north so the smoke trip would stay above 12 s (`DECISIONS.md:118`). The bears then walk to the edge, so the extra metres are empty path. The opening minute is walk, a short fight, walk home, repeat.

## 3. The kill reads as oversized steaks on a pile of bodies

- **Where:** `src/autoload/Config.gd:251, 289`; `tools/blender/make_meat.py:32`; `src/systems/bear.gd:242-257`; `src/systems/bear_field.gd:68-71`.
- **Evidence:** Meat is drawn at `piece_scale` 1.5. The steak radius is 0.34 m in the model, so a piece is about 1.0 m across, close to a 0.75-scale bear's body width. In `bear_death_1080x1920.png` two steaks sit on the dying bear and cover the hunter; 430 meat pixels fall inside the hunter's coat box. `meat_drop_1080x1920.png` shows two steaks stacked on the corpse, bbox 260 by 263 px. `meat_pickup_1080x1920.png` has 1521 meat pixels inside the hunter box. In `bear_death_1080x1920_sheet.png` frames 2-8 the steaks, sparks, slash ring and health pips share the same clump, and the fallen bear is hard to tell from the neighbour. Death-sheet crop diffs fall to a median of 3.59 after the burst. Live death frames `/tmp/critic-core/frames/death_04.png` through `death_08.png` show the same overlap, with a steak across the hunter's head during pickup.
- **Why it matters:** SPEC 12.2 puts the most effort on the hit and death, and SPEC 14 asks for a meat fountain. The reward moment is the muddiest frame in the loop. Two steaks hide the body that just died.

## 4. Facing north, the swing is a side pose and the spear disappears on the strike

- **Where:** `tools/blender/make_hunter.py:179-188`; `src/ui/feedback.gd:157-172`; `scenes/player/player.gd:107-112`; `src/autoload/Config.gd:204-212`.
- **Evidence:** The camera sits on +Z and the hunt walks north, so the common view is the hunter's back. `mid_swing_1080x1920.png` and the crop `/tmp/critic-core/mid_swing_crop.png` show the spear held out to the left, away from the three bears in front, with a faint ring on the snow. In `/tmp/critic-core/west/north_01.png` the spear is visible on the windup. In `north_02.png`, `north_03.png` and `north_06.png` the spear is gone behind the coat and the hit is a pale crescent plus sparks. `bear_hit_1080x1920.png` and `bear_hit_1080x2400.png` show the same: a wide slash over the hunter, the spear a short stub. West and east staged swings (`west_02.png`, `east_02.png`) do show the spear. `choose_hand` only mirrors when `abs(aim.x) >= 0.5`, so a north aim keeps the last hand and the strike stays behind the body.
- **Why it matters:** SPEC 12.2 says the swing is seen ten thousand times and must read as windup, strike and follow-through. The view the player uses for every trip does not show the strike.

## 5. Two swings in five still hit only one bear

- **Where:** `src/systems/player_combat.gd:73-93, 121-135`; `src/autoload/Config.gd:193-200`; `src/systems/bear.gd:126-131`.
- **Evidence:** In the 3-minute emptied-fire run, 27 of 65 swings (41.5%) hit exactly one bear. The histogram was 27 singles, 34 doubles, 4 triples. Average bears per swing: 1.65. The stand-still hold run was worse: 22 of 44 swings (50%) were singles, average 1.57. `mid_swing_1080x1920.png` shows three bears in a line ahead of the hunter, with the slash on the nearest body. Fight-pair spacing in the rhythm run had a median of 1.86 m and a minimum of 1.68 m, so a pack can sit in reach, yet many swings still resolve as a duel with the lead bear.
- **Why it matters:** SPEC 1 asks for an automatic area attack. Sweeping a group is the spectacle. Here a large share of swings is still one bear taking one hit, three times per kill.

## 6. The walk cycle does not read from the game camera

- **Where:** `scenes/player/player.gd:139-157`; `src/autoload/Config.gd:21-24`; `reports/shots/hunter_walk_1080x1920_sheet.png`.
- **Evidence:** The walk sheet is twelve frames over about a second, hunter seen from behind on the path. Coat boxes stay 85-97 px tall and 64-69 px wide; centres barely move. Hunter-crop mean absolute diffs between frames have a median of 4.04, against 10.23 on the swing sheet. The coat hides the legs. The spear stays on the same side. Footprints are the main sign that the hunter moved. The same frozen back view fills the commute that takes most of each trip.
- **Why it matters:** Walking is the only verb (SPEC 6.1) and it occupies most of the 60 s opening. A walk that does not read makes that commute look like sliding.

## 7. Pack bears overlap while they fight

- **Where:** `src/systems/bear.gd:310-325`; `src/autoload/Config.gd:129, 183-184`; `tools/blender/make_bear.py:38-40`.
- **Evidence:** Separation is 1.7 m, with `depth_weight` 0.85. The bear body blob is 0.95 m half-length and 0.62 m half-width, times `body_scale` 0.75, so a body is about 1.43 m long and 0.93 m wide. Centres 1.68-1.86 m apart therefore overlap along the length. Rhythm `min_pair` was 1.67 m. `bear_field_1080x1920.png` shows two tight clumps. `north_forest_1080x1920.png` shows the herd as one overlapping pile in front of the hunter. Death and swing frames show the same merge: the dying bear and the neighbour share one silhouette under the steaks.
- **Why it matters:** Calm, separate bears are the backdrop of every fight. Overlapping bodies make the pack look like one lumpy prop, and they hide which bear was hit.

## 8. The slash crescent covers the hunter

- **Where:** `src/autoload/Config.gd:207-212, 230`; `src/ui/feedback.gd:120-172`.
- **Evidence:** The slash runs from radius 1.5 m to 2.1 m at height 1.35 m, span 110°, alpha 0.75. The hunter is drawn at scale 1.6. In `bear_hit_1080x1920.png` and `bear_hit_1080x2400.png` the crescent wraps the hunter's shoulders and the bear, and it is the brightest shape in the fight. `hunter_swing_1080x1920_sheet.png` frames 3-7 show the same ring around the hunter. North strike frames (`north_03.png`) put the crescent where the spear should be.
- **Why it matters:** SPEC 12.1 says the player must be the first thing the eye finds. On the hit frame the slash is larger than the hunter and hides the coat, the pack and the spear.

## 9. The carry tag covers the fight and the tower

- **Where:** `src/systems/carry.gd:36-47, 93-112`; `src/autoload/Config.gd:259-264, 281-284`.
- **Evidence:** The tag uses font 72, outline 20, pixel size 0.011, `no_depth_test`, and sits at least 3.3 m up. In `hunter_swing_1080x1920_sheet.png` the `2/5` tag sits on the bears for all twelve frames. In `deposit_5_1080x1920.png` `2/5` floats over the path while steaks are already on the fire. `stack_5_1080x1920.png` and `full_tag_1080x1920.png` put a yellow FULL above the hunter, 193 by 63 px. `stack_18_1080x1920.png` puts FULL over the treeline, 213 by 69 px. `stack_50_1080x1920.png` puts FULL at the top of the frame, 256 by 83 px, while the hunter coat box shrinks to 164 px tall.
- **Why it matters:** SPEC 6.5 says the stack is the star. The tag is larger than the hunter's head and sits on the action the player is meant to watch.

## 10. The fire rack stops at six pieces, and the first pour still clumps

- **Where:** `src/systems/fire.gd:19, 91-94`; `src/autoload/Config.gd:298-303, 318`; `src/systems/deposit.gd:51-56`.
- **Evidence:** `rack_shown` is 6. `add_raw()` still increments `raw` past 6, but only slots 0-5 hop onto the tray. After the sixth piece the rack looks the same through piece 40. `deposit_1080x1920.png` shows a short tray stack beside the flame. Lab pour of 5 pieces launched at 0.02, 0.18, 0.33, 0.47 and 0.60 s (span 0.58 s) with at most 3 airborne. `deposit_5_1080x1920.png` still shows steaks overlapping on the flame and on the hunter's head, because each piece is drawn at scale 1.5. SPEC 6.6 asks for raw meat waiting visibly on the rack, and SPEC 14 asks for pieces that arc in quick rhythm.
- **Why it matters:** The pour is the payoff of the trip. The first five-piece pour is a short clump, and the fire never shows that it is filling toward the limit that later stops the loop.

VERDICT: FAIL
