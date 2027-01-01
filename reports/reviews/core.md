# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `cf77549`. Scope: movement, bears, swing, hits, death, meat burst, pickup, stack and pouring into the fire. Later-phase work was not judged.

The loop works and each single beat has feedback. Over a minute of play it is still thin to watch. The area attack is nearly always a duel, a kill pays out two steaks, and about eleven seconds pass between one trip's last kill and the next trip's first. The economy cannot fix that rhythm later (SPEC 17).

## Evidence used

- All stills in `reports/shots/`, the 1080x1920 contact sheets, the 1080x2400 swing and death sheets, `stats.json` (no meaningful clipping) and `reports/bot/smoke.json`.
- I reran the smoke bot. It reproduced `first_kill_s` 4.65, `trip_median_s` 13.12, 0 stuck events and 0 errors.
- My own probes are in `/tmp/critic-f35-q7/`. `probe.gd` and `p3.gd` extend the bot, record its rhythm and empty the fire so runs last three minutes. `reseed=N` changes the game's random seeds, because the bot's `seed` argument does not reach them. `dmg=N` adds damage in the probe only, since `player_combat.gd:72` always uses level 0. `lab.gd` runs isolated checks. `vis.gd` renders extra sequences at 540x960.

## 1. The area attack is almost always a one-on-one fight

- **Where:** `src/autoload/Config.gd:128-129, 161-164, 184, 191-193`; `src/systems/bear.gd:97-121, 286-312`; `src/systems/player_combat.gd:71-90`.
- **Evidence:** In three 3-minute bot runs (default seeds, `reseed=11`, `reseed=22`), 236 of 267 swings (88%) hit exactly one bear, an average of 1.12 bears per swing. The first trip's nine swings were all single hits. Pushing continuously into the herd gave 1.09. Deliberately steering between the closest pair gave only 1.30 and 1.31. `tools/econ_sim.py:32` assumes 1.6. The geometry explains it: bears stay 2.3 m apart east-west and about 3.1 m north-south, are held 2.3 m from the hunter, and the swing starts at 2.6 m, so the hunter engages the nearest bear before a second one is in reach. Each bear also sidesteps to its own side of the hunter, which can split a pair.
- **Why it matters:** SPEC 1 asks for an "automatic area attack". Sweeping through a group is the main spectacle of this genre. Here the player repeats the same three-hit duel.

## 2. Most of every trip is walking across empty snow

- **Where:** `src/autoload/Config.gd:62-65` (field A at z -18 to -29, moved there per `DECISIONS.md:114`); `src/systems/bear_field.gd:122-131` (respawns in the northern 60%).
- **Evidence:** In the default 3-minute run, the gap from a trip's last kill to the next trip's first kill had a median of 11.3 s (10.1 to 12.8 s). Those gaps fill 135 s of the 180. The hunter spent 44-47% of the time south of z -15.5 and only 24-27% swinging. In `live.png`, sampled every 2.5 s for 30 s, about half the frames show the hunter alone on the path. The round trip is roughly 40 m. `econ_sim.py:12` models 26 m. Total trip length is still close to the model (13-14 s against 12.5 s before cash and slack), because the fighting itself is quicker.
- **Why it matters:** The opening minutes, when a player decides whether to stay, are mostly commuting. Collecting cash in phase 4 adds a short errand but leaves the long walk in place. The opening timings look fine (full at 10.6 s, first deposit at 15.4 s) partly because the hunter starts 3 m north of the drop zone.

## 3. A player who stands still to fight often leaves the meat behind

- **Where:** `src/systems/meat_pool.gd:107-119, 184-190`; `src/autoload/Config.gd:234, 241-242, 270`.
- **Evidence:** The two pieces leave at about ±52° from the line to the hunter (`fan_deg` 75 × 0.5 × 1.4), so much of their travel is sideways. In `lab.gd`, 20 of 60 pieces settled inside the 2.0 m magnet after a kill at 2.6 m, the average hit distance, and 2 of 60 at 2.9 m. In live play where the hunter waited 1.6 s after a kill (`p3.gd m2=hold`), 16 of 34 pieces were still on the ground. `dW.png` and `dE.png` end with both steaks lying out of reach. The stock bot hides this by stepping forward 0.5 s after each kill (`tools/bot/run_bot.gd:198-201`).
- **Why it matters:** `DECISIONS.md:111` and `:115` intend the reward to come to a hunter who stands and fights. Instead the payoff stalls just outside reach and the player has to nudge forward to finish it.

## 4. Pouring destroys meat when the fire nears its limit

- **Where:** `src/systems/deposit.gd:43-48, 94-95, 114`; `src/systems/fire.gd:79-85`.
- **Evidence:** `can_accept()` ignores pieces already in the air, and `add_raw()` silently drops any that arrive at a full fire. Measured in `lab.gd`: 5 carried with 38 in the fire loses 3; 12 carried with 36 loses 8; 50 carried into an empty fire loses 10. `tests/test_deposit.gd` has no test at the limit.
- **Why it matters:** SPEC 6.6 says the rest stays on the player's back, and SPEC 6.1 says the player is never punished. Once cooking arrives and a backed-up fire is the intended bottleneck, this deletes the player's haul. The limit itself is fine. Losing the overflow is the defect.

## 5. The kill reads as clutter over the body, with little meat

- **Where:** `src/systems/bear_field.gd:68-89`; `src/systems/bear.gd:218-232`; `tools/blender/make_bear.py:88-101`; `src/autoload/Config.gd:239-243, 272`.
- **Evidence:** Two steaks rise only 0.8-1.2 m above their spawn point and tilt at most 0.25 rad, so they float as flat discs. In `bear_death_1080x1920.png` they overlap each other on top of the bear and render a dull mauve (about RGB 106, 74, 85, against 186, 89, 98 in `meat_drop`). Sparks, seven hard snowballs and a ring all land on the body in the same 0.3 s in which it rolls. The roll stops near 100°, so the legs never point up as the clip comment promises. In `bear_death_1080x1920_sheet.png` frames 2-8 the corpse merges with the bear behind it, and in `dW.png` the fallen pose is hard to tell from a standing one. The body then shrinks to 30% scale. The side view in `dE.png` is the one case where the fall reads well.
- **Why it matters:** SPEC 12.2 puts the most effort on the hit and death, and SPEC 14 asks for a "meat fountain". With one kill every few seconds, this is the reward moment, and it is the muddiest frame in the loop.

## 6. The swing depends on direction, and the slash runs ahead of the spear

- **Where:** `tools/blender/make_hunter.py:180-209`; `src/ui/feedback.gd:146-164`; `src/autoload/Config.gd:200-205`.
- **Evidence:** The spear tip covers about 180° in five frames (0.13 to 0.22 s in `lab.gd`), so the white crescent does most of the work. The crescent starts at 0.13 s with its leading edge already in front and eases out, while the spear is still behind. In `sw_W12.png` frame 4 and `sw_E12.png` frame 4 the crescent has reached the bear and the spear has not. Facing west (`sw_W.png`, `hunter_swing_1080x1920_sheet.png` frames 2 and 8) the spear is mostly hidden behind the body during the windup. Facing north, the windup in `mid_swing_1080x1920.png` looks like a T-pose. The follow-through holds the spear about 65° off the target, and in `bear_death_1080x1920.png` it lies across the hunter's face. The same full-body clip plays while moving (`scenes/player/player.gd:127`), so the legs stop running.
- **Why it matters:** This motion "is seen ten thousand times" (SPEC 12.2). Bears are steered to the hunter's left and right, so the weaker west-facing view comes up constantly.

## 7. The tower stops growing after 20 pieces

- **Where:** `src/systems/carry.gd:155-163`; `src/autoload/Config.gd:40-41, 258, 269, 280`; `src/ui/camera_rig.gd:154-157`.
- **Evidence:** Tower height is 5.00 m at 20, 5.10 m at 26, 5.27 m at 36 and 5.50 m at 50, always with the same 20 drawn steaks. On screen, `stack_50_1080x1920.png` is only about 13% taller than `stack_18_1080x1920.png` (544 px against 483 px), because the camera keeps pulling back until 40. The sway itself is good: about 1.4 m of lean and a 0.7 m overshoot on a stop.
- **Why it matters:** "The stack is the star of the game" (SPEC 6.5). The last three backpack upgrades, and the final 30 pickups of a big trip, add almost nothing visible. That removes the main visual reward the economy is meant to sell.

## 8. The first pour is one brief clump

- **Where:** `src/systems/deposit.gd:49-54, 99-116`; `src/autoload/Config.gd:287-290`.
- **Evidence:** Five pieces leave the stack in 0.23 s and each flies for 0.42 s, so all five are airborne together. In `deposit_5_1080x1920.png` and `dep5.png` they travel as an overlapping lump. The count drops at launch, so the tag vanishes before the first piece lands. Each piece disappears in the flame and reappears on the tray 1.45 m to the left. The 18-piece pour in `deposit_1080x1920.png` reads much better.
- **Why it matters:** SPEC 14 asks for pieces that "arc in quick rhythm". The five-piece pour is the player's first payoff and lasts well under a second after a trip of about 14 s.

## 9. Bears skate, get shoved, and can crowd the hunter

- **Where:** `src/systems/bear.gd:81-85, 114-121, 136-139, 303-312`; `src/systems/bear_field.gd:122-131`; `src/autoload/Config.gd:131, 160`.
- **Evidence:** Bears translate immediately while turning at 3.2 rad/s, and sidestep at 3.0 m/s using the same 1 s walk clip as the 0.8 m/s wander. In the bot runs, roughly a fifth of moving time was more than 60° off the bear's facing, rising to 39% of fight movement when the hunter kept pushing. `_keep_off_player()` displaces a bear instantly, so a hunter walking into one bulldozes it, even mid-flinch. That pushing run also produced 9 misses in 103 swings. At a field corner the clamp wins and the gap fell to 1.41 m. With 12 capacity and 2 damage, 3 of 55 respawns appeared within 2.3 m of the hunter, because `_free_spot` ignores the player. The respawn "puff" is a single flattened sphere (`respawn.png`).
- **Why it matters:** Calm, believable bears are the backdrop of every fight. Sliding and shoving make the herd look like objects being pushed around.

## 10. Nothing keeps the hunter in the clearing

- **Where:** `tools/build/build_main.gd:197-203, 497-508`; `src/autoload/Config.gd:55, 61, 70`.
- **Evidence:** The only walls outside the fence are 44 m from the origin, while the treeline starts near x = ±11 and z = -33. Pines, rocks and the fire have no collision. Walking 1.3 s north from z = -30 or 1.2 s east from x = 9 put the hunter inside the trees and out of sight (`forestN_540x960.png`, `forestE_540x960.png`).
- **Why it matters:** SPEC 7 says the forest closes the world and trees must not hide the player. A fight at the edge of the field is only a few metres from that treeline, and a thumb that drifts there loses the hunter.

VERDICT: FAIL
