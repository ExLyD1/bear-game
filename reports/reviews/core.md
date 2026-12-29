# F3.5 core review — hunting and carrying

Independent critic for the phase-3 kill point (SPEC §17). Scope: whether hunting and carrying are fun **to watch**, judged from the current stills, contact sheets, `reports/shots/stats.json`, `reports/bot/smoke.json`, and the listed gameplay/art code. Missing phase-4 economy, sound, and the guide arrow are noted only where they change what the pictures show. They are not automatic fail reasons.

I opened every listed 1080×1920 and 1080×2400 still and sheet.

---

## 1. What the pictures actually show

**Opening and field.** `first_second_1080x1920.png` and the 2400 twin show a tilted portrait camera over flat blue-grey snow, a pine wall, pale hills, and light falling flakes. Three cream bears stand in a row farther up the field. Closer to camera, a small blue hunter with a pale hood stands beside a larger cream bear. A thick brown plank — the spear — sits beside the hunter and is almost as tall on screen as the hunter’s body. The lower third of both frames is empty snow. Sampled snow is `(161, 181, 199)` (`#a1b5c7`), not the SPEC §12.1 starting snow `#b9cfe0`. On 1080×1920 the lower third is 100% that snow colour (691200 / 691200 pixels). The 2400 frame is the same, with even more empty snow below.

`bear_field_1080x1920.png` / `1080x2400.png` show the hunter facing a cream bear. The spear crosses the bear’s head. A pale faceted blob sits above the pair. Grey square stamps lie on the snow. The hunter is a small blue shape; the bear is the larger mass.

`north_forest_1080x1920.png` / `1080x2400.png` show the hunter overlapping a white-flashed bear, the spear poking out under the bodies, a trail of grey squares, and a large cream bear cropped by the bottom edge. This is a combat overlap, not a quiet forest walk.

**Combat stills and swing sheets.** `mid_swing_1080x1920.png` and `bear_hit_1080x1920.png` (and the 2400 twins) show the bear turned almost fully white. The hunter’s hood and the bear’s head merge. The spear is a short brown stub, mostly hidden. There is no readable windup, no clear strike pose, and no snow spray around the hit. A few grey squares and white specks sit on the snow. The white flash itself is obvious: the hit bear is the brightest object in the frame.

`hunter_swing_1080x1920_sheet.png` and `hunter_swing_1080x2400_sheet.png` are 12 frames over about a second. The hunter stays a small blue-and-white blob. The spear changes angle from cell to cell and passes through the bear in several cells. The bear flashes white, returns to cream, and flashes again. The hunter’s legs and torso barely change silhouette. At sheet scale the swing reads as a plank rotating through a bear, not as windup → strike → follow-through.

**Death and loot.** `bear_death_1080x1920.png` / `1080x2400.png` show a flattened cream bear, two red steaks sitting above its back, and the hunter standing beside it with the spear laid across the body. `meat_drop_*.png` is the same beat a moment later: the bear is paler and flatter, the two steaks hang in the air. `meat_pickup_*.png` shows one steak in the air left of the hunter; the other piece is gone. The steaks are readable as meat.

`bear_death_1080x1920_sheet.png` and the 2400 sheet are the strongest hunting sequence in the set: white flash, bear flattening and sinking, two steaks appearing, then the steaks moving toward the hunter until the body is gone. The burst is two pieces, which matches polar meat = 2. It is a readable loot beat. It is not a fountain.

**Carry tower and sway.** `full_tag_*.png` and `stack_5_*.png` show the hunter from behind with a short column of about five steaks and a white **FULL** label. The two stills are nearly the same moment: meat occupies about 47×76 px in both 1920 frames. `stack_18_*.png` is a taller, slightly uneven column with **FULL** at the top. `stack_50_*.png` is a long steak tower that stays on screen, including on 16:9. The tower is the first thing the eye finds in the 50-stack shots. The hunter still holds the spear out to the side like a plank. On 2400, the camp fence appears at the bottom of the stack stills.

`stack_sway_1080x1920_sheet.png` and the 2400 sheet show the hunter strafing with a full tall stack. The column lags and leans, then straightens. The lean is visible and comic. It does not look like a broken mesh.

**Walk sheet and deposit.** `hunter_walk_1080x1920_sheet.png` and the 2400 sheet show the hunter walking among bears. The figure is tiny in each cell. The spear stays glued across the body. Grey squares mark the path. The gait is hard to read at this size.

`deposit_1080x1920.png` and `deposit_1080x2400.png` show the fenced camp, brown earth, a pale drop disc, the hunter still carrying a tall stack, steaks piled on the fire stones, and the tag **9/18**. The fire model in `tools/blender/make_fire.py` includes a flame blob, but neither deposit still shows a readable orange flame. The destination reads as a heap of meat on stones.

**Stats.** Every file in `reports/shots/stats.json` reports `clipped: 0.0` and `dark: 0.0`. Colour counts sit between 86 and 175. Exposure is clean. The problems are composition, silhouette, and motion.

**Bot smoke.** `reports/bot/smoke.json`: 180 s, `first_kill_s` 3.78, `trip_median_s` 17.20 (inside the SPEC §6.2 15–30 s band), `stuck_events` 0, `script_errors` 0, `slowest_frame_ms` 16.67. The loop runs. That does not make the hunt pleasant to watch.

**What the shot tool actually captured.** `tools/shots/take_shots.gd` queues `first_second` at frame 12, then teleports the hunter to `(0, 0, -16.6)` at frame 14. The still is saved five frames after it is queued, so the picture named first second is already in Field A. `north_forest` is queued after a teleport to `z = -22.6`, and the saved frame shows a live hit. The combat stills are staged: `_hold_swing_stage` pins the hunter at `(1.50, 0, -18.75)` and the bear at `(-0.55, 0, -18.75)`, 2.05 m apart, inside `player_gap` 2.1 m.

---

## 2. Ten worst remaining problems

**1. The swing does not read as a strike at the game camera.**  
SPEC §12.2: the swing must show a windup, a fast strike, and a follow-through, and it is seen ten thousand times. `hunter_swing_1080x1920_sheet.png` and the 2400 sheet show a small hunter whose spear changes angle while the body stays almost still. `mid_swing_1080x1920.png` hides the weapon behind the hood and the flashed bear. `tools/blender/make_hunter.py` `swing()` does key windup / strike / follow on `arm_r` and `spine`, and `player_combat.gd` `_play_swing` speeds the clip to `swing_interval` 0.5 s. From the game camera that work does not survive. A paying player would watch this motion for the whole hunt. Right now the hunt looks like a plank ticking against a bear.

**2. The spear clips through the bear and reads as a wooden plank.**  
`bear_field_1080x1920.png`, `bear_hit_1080x1920.png`, `north_forest_1080x1920.png`, and several swing-sheet cells show the shaft inside the bear mesh. `make_hunter.py` builds the spear as `box("spear", (0.42, -0.28, 0.92), (0.22, 0.22, 1.18))` — a 0.22 m thick bar. Idle and run lay that bar across the body “so the game camera sees a shaft, not a stick.” The result on screen is a brown board as prominent as the hunter. Staged combat places the pair 2.05 m apart, so the long bar has nowhere to go except through the target. Cartoon hits need a readable contact. This contact looks like a mesh error.

**3. The player is not the first thing the eye finds in the hunting shots.**  
SPEC §12.1: “The player must be the first thing the eye finds in every screenshot.” In `first_second_1080x1920.png` the eye lands on the three bears in a row and on the nearby bear, which is larger than the hunter. The hunter’s spear bbox is about 81×148 px; the nearby bear mass is about 196×259 px. The blue parka helps, but the figure is small, the hood is pale, and the plank competes with the body. In combat stills the white bear wins the frame. Only the tall stack shots put the player’s load first. The bait-ad fantasy starts with a lone hunter you can spot at a glance. These hunting frames do not do that.

**4. Hit feedback is a white flash with no readable impact.**  
SPEC §6.4 and §14 ask for flinch, white flash, small push, tiny snow burst, squash, and a 0.05 m camera nudge. The flash is present and strong in `mid_swing_*` and `bear_hit_*`. The stills do not show a snow burst, a readable squash, or a flinch pose. `bear.gd` `take_hit` does set freeze, squash, flash, 0.08 m push, and the `flinch` clip. `bear_field.gd` `_on_bear_hit` calls `_burst`, which reuses the respawn sphere (`SphereMesh` radius 0.82, growing toward 1.85). `bear_field_*.png` shows that as a pale blob sitting in the field, not as a spray at the point of contact. `mid_swing` and `bear_hit` show almost no burst at all. The hit reads as “the bear turned white,” then the next swing. That is a state change, not a satisfying smash. Sound and vibration are later work; the visible burst is phase-2/3 feel and it is missing from the pictures.

**5. Death stills are a pancake and two steaks, not a burst.**  
`bear_death_*.png` and `meat_drop_*.png` show a flattened bear with two steaks resting on or just above the body. The death sheet proves the sink and the magnet work. SPEC §6.4 wants the `death` clip, a pop, meat flying out in an arc, and the body sinking within 0.8 s. `bear.gd` `_step_death` sinks and scales the body; `meat_pool.gd` pops pieces upward. Two polar steaks is the correct count. On the hero stills the pop is weak, the steaks sit on the carcass, and the hunter’s spear lies across the body like dropped lumber. The sheet is acceptable as a sequence. The stills a store page would use are limp.

**6. Deposit pours into a fire with no visible flame, and the meat buries the pit.**  
SPEC §6.6 and §14: pieces arc into the fire, raw meat waits on the rack, the fire flares. `deposit_1080x1920.png` and `deposit_1080x2400.png` show arcs and a remaining **9/18** stack, which is the right idea. They do not show a flame. A loose warm-pixel scan of the 1920 deposit still found only meat-pink pixels, not a fire-orange flame. `make_fire.py` has a small flame blob; `fire.gd` `_show_rack` stacks scaled steaks (`piece_scale` 1.7) and `flare()` only pulses the whole fire node for 0.22 s. The pile covers the stones. Cooking and customers are phase 4. The phase-3 beat is “meat pours into the fire.” The pictures show meat pouring onto a covered stone ring.

**7. Portrait framing spends the bottom of the phone on empty snow.**  
On `first_second_1080x1920.png` the lower third is a flat field of `(161, 181, 199)`. The 2400 twins add more of the same. Combat, death, and pickup all happen in a small cluster near the middle, with a large empty foreground. `Config.CAMERA` sits 7.0 m behind and 8.5 m up, pitch 50°, `look_height` 1.1. The hunter is kept near mid-frame, and the leftover portrait height becomes unused snow. A stranger’s thumb lives in that empty band, and the hunt never fills the phone. This is a watchability problem, not a missing HUD.

**8. Footprints are grey squares, and the walk cycle is too small to read.**  
SPEC §14: running shows small snow puffs and footprints that fade. `snow_fx.gd` drops a `BoxMesh` of `0.18 × 0.02 × 0.32` in colour `#7e94a8`. `north_forest_*.png`, `bear_field_*.png`, and both walk sheets show those stamps as grey rectangles. They do not read as boots in snow. `hunter_walk_1080x1920_sheet.png` puts the hunter in a tiny cell among larger bears; the leg cycle and the spear bob do not read. The carry fantasy needs a readable walk home. These sheets show a small figure sliding past bears.

**9. The starting stack is a short stub, and the carry pose is still “person holding a plank.”**  
SPEC §6.5: the stack is the star of the game. `stack_50_*.png` and `stack_18_*.png` deliver that. `stack_5_*.png` and `full_tag_*.png` show a column only about 76 px tall — a handful of steaks over the hood. Starting capacity 5 is the design, and the first trip is that short stack. The first-minute carry does not yet look like the bait-ad tower. In every stack still the spear still sticks out sideways. `make_hunter.py` `carry_idle` / `carry_run` keep the same across-body spear pose as idle. The hunter hauling 50 steaks still reads as a blue figure with a board, plus a tower behind.

**10. The evidence pack does not show the first second, and the “north forest” still is a clipped hit.**  
SPEC §16.3 asks for a first-second picture and contact sheets a critic can trust. `take_shots.gd` queues `first_second` at frame 12 and moves the hunter into the field at frame 14, before the queued save lands. The saved first-second frames show Field A, not the hunter at the north gate with three bears in view (SPEC §6.3). `north_forest` is saved after a teleport to `z = -22.6` and shows the hunter inside a flashing bear. Combat stills are held in place by `_hold_swing_stage`, which also hides the other bears. A maintainer cannot use these files as proof of the opening or of live spacing. A player never sees the filenames, but the hunt they do see is the same clipped, undersized fight the staged stills show.

---

## 3. What is already good enough to keep

- **The loop runs.** Smoke: first kill at 3.78 s, median trip 17.20 s, no stuck events, no script errors, 16.67 ms frames in the report. Keep the hunt-and-return rhythm.
- **White hit flash.** The flashed bear is unmistakable in the combat stills and both swing sheets. Keep the overlay in `bear.gd`.
- **Death sequence on the sheet.** Sink, two steaks, magnet flight. Keep `bear.gd` death sink, `meat_pool.gd` bounce and arc, and the 0.8 s clear.
- **Meat reads as meat.** Red steaks with a pale rim are clear in drop, pickup, stack, and deposit stills.
- **Tall stack as inventory.** 18 and 50 are readable towers; 50 stays on screen on both aspect ratios. **FULL** is readable. Keep one-column stacking, the 20-piece draw cap, and the compressed height above that (`carry.gd`, `Config.CARRY`).
- **Stack sway.** The sway sheets show lag and lean without a broken mesh. Keep the spring; the carry half is closer to ready than the hunt.
- **Deposit arcs.** Pieces leave the stack and travel toward the fire. Keep the pour timing and the flight pool in `deposit.gd`.
- **Fixed portrait camera and clean frames.** No clipped or dark shots in `stats.json`. Pines, hills, and falling snow already give a cold field. Keep the camera rig.
- **Bear look.** Cream low-poly bears read as bears at this camera, including the walk sheet.

---

## 4. Verdict

Hunting is the front half of the core, and it is not fun to watch. The swing does not read, the spear clips, the hunter loses the frame to bears and empty snow, and a hit is a white flash without a burst. Carrying is better: the tall tower, **FULL** tag, and sway sheet are worth keeping. SPEC §17 says nothing later repairs a dull core. I would not hand this hunting-and-carrying core to a paying player today.

VERDICT: FAIL
