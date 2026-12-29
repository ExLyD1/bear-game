# F3.5 core review: is hunting and carrying fun to watch?

Independent critic for the kill point after phase 3 (SPEC.md section 17), judging commit `0f5757d`. I could view images. I looked at all 48 PNGs under `reports/shots/`: 13 stills at each of 1080x1920 and 1080x2400, the four contact sheets at both sizes, and 14 frames in `probe_swing/`. I read `reports/shots/stats.json`, `reports/bot/smoke.json`, and the code that produces the pictures.

**Answer: no.** The loop works and keeps roughly the right schedule, but the two things a player watches most are broken in motion. On the walk home the meat stack floats in the air away from the hunter, and the run animation stops after one second so the hunter glides. The swing, the hit and the kill have little weight, and the reward takes about two seconds to arrive.

Cooking, money, sound, HUD polish and the guide arrow are later work and play no part in this verdict. Neither does the empty camp yard, which later phases fill.

## How I measured

- Screenshot names below are in `reports/shots/`. Pixel positions refer to the 1080x1920 still unless stated.
- "Bot run" means the unmodified `tools/bot/run_bot.gd` (smoke, seed 1), extended by a scratch script in `/tmp/c9/` that only records events. It reproduced the official numbers: first kill 3.70 s, median trip 17.78 s.
- "Live frame" means a frame I rendered from that same unstaged bot run with the Mobile renderer at 540x960, saved to `/tmp/c9/live/`. I added these because the official stills avoid the angles that real play uses (problem 10).

## What the pictures show

The 1080x2400 set has the same content at the same scale, with 240 px more above and below. In the combat stills that extra space is sky and bare snow.

- **`first_second`**: The hunter stands at the open gate with his back to the camera. Six cream bears stand in two rows of three beyond a wide strip of snow. A faceted yellow egg of a flame sits over the fire pit, and a pale disc marks the drop zone. The blue coat is easy to find. The hunter is about 205 px tall (hood top y 835, boots y 1040), 11% of the frame.
- **`bear_field` and `north_forest`**: The herd stands in front of the pines. The weapon hangs head-up beside the left side of the screen, a short plank with a dark lump on top. Footprints are hard-edged slate rectangles.
- **`mid_swing`**: One bear, side-on, up and to the left. The hunter's hood covers the bear's muzzle. The plank sticks out behind the hunter to the right, about 75 px long.
- **`bear_hit`**: The bear is paler and slightly wider. The dark head of the weapon sits at the bear's chest with three small white puffs around it, and the plank points down and away from the bear.
- **`hunter_swing` sheets**: Frames 1 to 2 still show the staged flash. Frames 3 to 7 show the weapon hanging. Frames 8 to 9 swing it behind the hunter, and frame 10 puts it beside the bear's head. The bear does not react in frames 10 to 12. Legs and torso barely change.
- **`bear_death` and `meat_drop`**: Two steaks rise together over a bear that is still standing. The two stills are nearly the same moment.
- **`bear_death` sheets**: The bear widens and sinks while still facing the camera, and is gone by frame 7, about half a second in. The steaks climb toward the treeline and are still in the air at frame 12.
- **`meat_pickup`**: One steak rests between the hood and the top of the pack, with "1/5" off to the upper right. No second steak is visible in flight.
- **`full_tag` and `stack_5`**: Five steaks in a short column, about 120 px tall, covering the right half of the hood. "FULL" floats up and to the right. Three frozen white puffs hang nearby.
- **`stack_18` and `stack_50`**: A tall, evenly twisted red column that hides the hunter's head. This is the strongest image in the set. The 50 stack is about 615 px tall against 445 px for 18.
- **`stack_sway` sheets**: The hunter runs left. The tower starts leaning hard to the left, in the direction of travel, swings upright by frame 11 and only begins to lean back in frame 12. Its base hangs in the air above and behind the pack.
- **`hunter_walk` sheets**: One second of running north. The legs alternate, the body stays upright, and a dotted line of tiny puffs runs between the footprints.
- **`deposit`**: An arc of steaks runs from the hunter's head into the flame. The remaining stack floats to the right of the hunter with "9/18" printed across it.
- **`probe_swing/`**: Fourteen older, untracked frames from about five hours before the current set, with a smaller hunter and a longer spear. I did not use them as evidence.

Answers to SPEC 16.3: the eye finds the blue coat first in the opening and the red tower first in the tall-stack stills. A stranger can guess that the bears are the target. The player is clear of the background. The tag text is small. Things float and clip, as listed below. Only the tall-stack stills come close to an image someone would tap.

## The first 60 seconds

From the bot run: first kill 3.7 s, first steak on the back 5.8 s, full at 12.8 s, first deposit 18.6 s. That is close to SPEC 6.3. Over the minute the bot made 35 swings, landed 31 hits and killed 10 bears. It spent 18.1 s swinging, 18.1 s in the field without swinging, 23.1 s travelling out and home, and 0.8 s pouring. About 70% of the minute is movement.

## Ten worst remaining problems

### 1. The stack floats free of the hunter, worst on the walk home

- **Where:** `src/systems/carry.gd:162, 182-192`; `src/autoload/Config.gd:192-193, 196`.
- **Evidence:** The first steak is anchored 3.02 m up and 0.92 m behind the hunter. The hood top is about 2.9 m (1.6 × 1.82) and the pack top about 2.3 m. From behind, perspective hides the gap. From the side it shows: in `deposit_1080x1920.png` and every frame of `stack_sway_1080x1920_sheet.png` there is open air between the pack and the lowest steak. On the run home the stack also trails 1.44 m backward (4.5 m/s × 0.32, confirmed in the bot run). In the live frame at 17.0 s the five steaks hover above the hunter with a gap of roughly half his height, and at 15.0 s they trail off to one side. The official stack stills all force the hunter to face north (`tools/shots/take_shots.gd:715-720`).
- **Why it matters:** SPEC 6.5 calls the stack the star of the game. The player carries a full stack only on the way south, which is the direction where it looks least attached.

### 2. Run, walk and idle animations play once and stop

- **Where:** `scenes/player/player.gd:73-78`; `src/systems/bear.gd:256-261`; `assets/models/hunter.glb.import`.
- **Evidence:** Every clip on both models loads with `loop_mode=0`. `run`, `carry_run` and the bear's `walk` last 1.0 s. `_play_clip` returns early when the clip name is unchanged, so nothing restarts it. In the bot run the hunter's clip had stopped for 17.7 of 37.7 s of movement (47%), and bears slid with a stopped walk clip for 36% of their walking time. The live frames at 15.0 s and 17.0 s show the same frozen pose. `hunter_walk_1080x1920_sheet.png` covers only the first second (`take_shots.gd:94-99`), so it cannot show this.
- **Why it matters:** Movement fills most of the minute. A character gliding across the snow in a fixed pose looks broken to any player.

### 3. The swing is a flick of a mallet, and the hunter hides the target

- **Where:** `tools/blender/make_hunter.py:57-58, 92-146`; `src/systems/player_combat.gd:109-118`; `src/autoload/Config.gd:21, 120, 152-156`.
- **Evidence:** The "spear" is a 0.13 × 0.13 × 0.48 box capped by a dark blob wider than the shaft. The strike takes 6% of the clip, 0.03 s at game speed, so on screen the weapon jumps from one pose to the next (`hunter_swing` sheet frames 9 to 10). The follow-through moves the arm by 0.1 to 0.22 rad, and the legs move at most 0.12 rad. In `bear_hit_1080x1920.png` the shaft points back toward the camera. In the live frames of the first fight (2.45 to 2.85 s) the hunter walks straight north and his hood and shoulders cover the lower half of the bear. The comments at `make_hunter.py:93-96` tune the poses to the two times the screenshot script seeks. `DECISIONS.md` records the hunter growing to 1.82 while the shaft shrank from 1.05 m to 0.48 m and the gap grew to 2.72 m.
- **Why it matters:** SPEC 12.2 says the swing is seen ten thousand times and deserves the most effort. It currently has no weight and no clear contact.

### 4. Hits barely register on the bear

- **Where:** `src/systems/bear.gd:56-66, 87-100`; `src/autoload/Config.gd:136-142`.
- **Evidence:** `take_hit` starts the 0.375 s `flinch` clip, but as soon as the 0.03 s freeze ends, line 63 replaces it with `idle`. The bot run measured 0.05 s of flinch, which is the first sliver of a sine curve. The push is 0.08 m, about 7 px, applied in one step. What remains is a 0.22 s flash that lifts the fur from about (186, 177, 163) to (216, 212, 205) in `bear_hit_1080x1920.png`, a squash, and three white puffs that sit against the pale bear. Nothing shows whether a bear has taken one hit or two.
- **Why it matters:** SPEC 6.4 requires a flinch and a push on every hit, and phase 2 is defined as "Hitting bears feels good." Thirty hits a minute with this little response feel flat.

### 5. Meat hangs in the air and scatters, so the reward comes late

- **Where:** `src/systems/meat_pool.gd:146, 160-177`; `src/autoload/Config.gd:165-174`.
- **Evidence:** Launch speed is 9.6 to 11.4 m/s up and 2.2 to 3.1 sideways. SPEC 8.3 gives 2.5 to 4 and 1 to 2. Pickup waits until the piece has fully stopped. In the bot run pieces peaked at 4.35 m, took 1.84 s on average to settle, and landed 4.26 m from the kill. The first kill at 3.7 s paid out at 5.8 s. Five of 20 pieces landed outside the clearing kept free of pines (`tools/build/build_main.gd:254-255`). Both steaks in `bear_death_1080x1920_sheet.png` are still airborne when the sheet ends. `DECISIONS.md:25, 38` says the pop was raised so the drop shot would catch it in the air.
- **Why it matters:** The kill and its reward are separated by two seconds of waiting and chasing. That chase is a large part of the 18 s spent in the field without swinging.

### 6. Death is a melt into the snow

- **Where:** `src/systems/bear.gd:103-113, 143-158`; `tools/blender/make_bear.py:83-95`; `src/systems/bear_field.gd:76-80`.
- **Evidence:** `kill()` cancels the flash of the killing blow. Sinking and flattening start at once, while the roll in the `death` clip is eased in with `k * k` over about 0.47 s. The body is therefore mostly underground before it tips. In `bear_death_1080x1920_sheet.png` the bear spreads, slides down face-first and disappears between frames 6 and 7. The "pop" only widens the body. The death burst reuses the three hit puffs at a smaller scale. Two steaks are the right count for a polar bear (SPEC 6.4), so the burst has to come from the presentation.
- **Why it matters:** SPEC 6.3 promises "a satisfying burst" and SPEC 14 a pop. This is the payoff of every fight, ten times a minute.

### 7. The camera pulls back 28% for five steaks, over featureless snow

- **Where:** `src/ui/camera_rig.gd:120, 153-157`; `src/autoload/Config.gd:35`.
- **Evidence:** Zoom follows `count / capacity`, so the starter stack of five gets the full pull-back that `DECISIONS.md:60` introduced for 50. SPEC 7 says up to 15%. In `stack_5_1080x1920.png` the column is about 70 × 120 px, 6% of the frame height. The ground has one flat colour, (162, 182, 200): 52% of `bear_field` and 71% of `mid_swing` are that exact shade, and everything more than 150 px below centre in `mid_swing` is empty. Falling snow exists only north of the hunter (`src/ui/snow_fx.gd:173, 183`).
- **Why it matters:** Filling the first stack should feel like a triumph. Here the hunter shrinks and the reward stays a stub in an empty field. Flat ground also weakens the sense of speed.

### 8. The herd stands still and every fight is one-on-one

- **Where:** `src/systems/bear.gd:59-66`; `src/autoload/Config.gd:62, 119, 154-155`; `src/systems/player_combat.gd:46-49`.
- **Evidence:** Bears stop and stare from 14 m, in a field 16 × 9 m. They spent 75% of the first minute in that state. They keep 2.8 m apart while hits reach 2.82 m, so none of the 35 swings in the first minute hit two bears (2 of 94 over three minutes). Swings start at 3.05 m but only connect within 2.82 m, and 4 of 35 missed, all with the nearest bear at 2.82 to 3.39 m. Combat also ignores a full stack: 5 swings and one kill happened while the bot was already full and heading home.
- **Why it matters:** The herd looks like statues, the automatic area attack from SPEC 1 never shows its area, and turning to fight on the way home works against the player.

### 9. The carry tag and the deposit are disconnected from the stack

- **Where:** `src/systems/carry.gd:52, 80-82, 142-143`; `src/systems/deposit.gd:89`; `src/systems/fire.gd:25-31`.
- **Evidence:** The tag is always 0.85 m to the world right of the hunter, whatever way he faces. "FULL" has glyphs about 24 px tall in `full_tag_1080x1920.png`, sits on top of a bear in the live frame at 15.0 s, and "9/18" crosses the stack in `deposit`. Pickups fly to a point above the hunter's centre and then jump to the offset stack. Deposited pieces leave from the hunter's head, so in `deposit_1080x1920.png` the stream starts away from the floating stack. The flare scales the whole fire, stones included, and the flame itself is a static faceted egg (`tools/blender/make_fire.py:40`).
- **Why it matters:** The tag is the only readout of carrying, and the pour is the end of every trip. Both read, but the jumps and offsets make them look unfinished.

### 10. The screenshot staging hides what players see

- **Where:** `tools/shots/take_shots.gd:132-136, 183-186, 220-235, 619-633, 715-720, 776-782`.
- **Evidence:** The staged bear is held 2.97 m away, outside the 2.82 m hit radius, so the live swing in `hunter_swing_1080x1920_sheet.png` never lands and the hit still is triggered by hand. The other five bears are removed. `_stand_for_sway` teleports the hunter without settling the stack, and `carry.gd:156` turns that jump into velocity, so most of the lean in the sway sheet is an artefact pointing the wrong way. The sheet ends before the hunter stops, so the wobble SPEC 6.5 asks for is never shown. `_freeze_pickup_flight` leaves frozen puffs in later stills. There is no view of carrying south or of running longer than one second.
- **Why it matters:** Many entries in `DECISIONS.md` tune the game to these frames. While the frames avoid real play, each fix can improve the screenshots and leave the game worse.

## What is good enough to keep

- **The loop and its schedule.** `smoke.json` reports 0 script errors, 0 stuck events, a first kill at 3.70 s and a 17.78 s median trip, inside the 15 to 30 s band.
- **The tall tower.** `stack_18` and `stack_50` read instantly and stay on screen. The spring model in `carry.gd:182-190` is a sound base.
- **The steak.** The red slab with a pale rim is readable on snow and on earth.
- **The hunter's colours.** Blue coat and white hood separate cleanly from snow, earth and pines.
- **The bears and the world.** The faceted bear, pines, fence and soft blue shadows share one style. All 34 entries in `stats.json` have `clipped` and `dark` at 0.0.
- **The pour.** The quick arc of steaks into the fire in `deposit` has the right rhythm.
- **Consistent framing.** Keeping the width fixed makes both phone shapes show the same play area.

VERDICT: FAIL
