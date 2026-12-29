# F3.5 core review: is hunting and carrying fun to watch?

Independent critic for the phase-3 kill point in SPEC.md section 17. I did not build this. I opened every PNG under `reports/shots/`: the 1080x1920 and 1080x2400 stills, the eight contact sheets, and the fourteen `probe_swing` frames. I also read `reports/shots/stats.json`, `reports/bot/smoke.json`, and the gameplay and art code named in the task.

Phase-4 economy, sound, HUD polish, and the guide arrow are missing. They change a few frames. They are not why this review fails.

## What the pictures show

The first second is a brown camp yard. In `first_second_1080x1920.png` the hunter stands at the north gate, about 143 px tall from hood to boots (pixels y 888–1030), which is 7.4% of the 1920 px frame. Six cream bears sit far up the snow. The campfire is a small yellow lump. The lower half of the frame is mostly empty dirt. `first_second_1080x2400.png` keeps the same hunter size and adds more empty dirt below. A stranger can find the blue parka. The picture still reads as a yard with distant animals.

`bear_field_1080x1920.png` and `bear_field_1080x2400.png` put the hunter in the snow with six bears ahead. The hunter stays a small blue figure. Most of the frame is empty snow. `north_forest_1080x1920.png` and `north_forest_1080x2400.png` show the same small hunter among pines, with a trail of dark dots behind the boots.

Combat stills isolate one bear. `mid_swing_1080x1920.png` and `mid_swing_1080x2400.png` show the hunter from behind, spear cocked out to the hunter's right, away from the bear on the left. The bear still has cream facets. About 77% of the 1920 still sits within a short distance of the two modal snow colours. `bear_hit_1080x1920.png` and `bear_hit_1080x2400.png` show the spear shaft running through the bear's head. The bear is a washed white shape. A small pale puff sits on its back. Unique 4-bit colours fall from 89 on the mid-swing still to 76 on the hit still (`stats.json`).

`hunter_swing_1080x1920_sheet.png` and `hunter_swing_1080x2400_sheet.png` are twelve frames over about a second. Cropped cells show the same beat twice: the bear flashes white, the spear sits in the head, then the spear hangs down while the hunter's body stays a still blob. The windup, the strike, and the follow-through never separate at this camera.

`bear_death_1080x1920.png`, `meat_drop_1080x1920.png`, and the matching 2400 stills show a rolled bear, two red steaks in the air, and a few white puffs. The two steaks occupy a cluster about 102×93 px. `bear_death_1080x1920_sheet.png` and `bear_death_1080x2400_sheet.png` show the bear flash, roll, flatten, and vanish. Two steaks remain on the snow. The hunter stands idle.

`meat_pickup_1080x1920.png` and `meat_pickup_1080x2400.png` freeze one steak in the air, about 51×34 px, above an empty back. There is no pickup contact sheet.

`stack_5_1080x1920.png` and `full_tag_1080x1920.png` show a full starter pack: a meat stub about 34×62 px on the hood, a readable FULL tag, arms held out, spear stuck out to the side like a baton. `stack_18_*.png` grows that stub into a readable tower about 251 px tall. `stack_50_*.png` grows it to about 403 px and keeps the top on screen. `stack_sway_1080x1920_sheet.png` and `stack_sway_1080x2400_sheet.png` show that tall tower leaning as the hunter runs. That lean is the clearest motion in the set.

`deposit_1080x1920.png` and `deposit_1080x2400.png` show the remaining stack pouring, a 9/18 tag, and a meat pile sitting on the fire. The flame is a yellow wedge about 52×120 px, half hidden by the rack.

`hunter_walk_1080x1920_sheet.png` and `hunter_walk_1080x2400_sheet.png` show a tiny hunter crossing snow. The gait is hard to read. The footprints stay dark pellets.

The probe frames split into two setups. `t_0.00`, `t_0.16`, `t_0.22`, `t_0.28`, `t_0.33`, `t_0.40`, and `t_0.50` keep six bears in view and show the spear as a short plank that rarely meets a body. `t_0.10`, `t_0.17`, `t_0.18`, `t_0.25`, `t_0.34`, `t_0.42`, and `t_0.55` swing at empty snow in front of the camp. None of the probe frames show a clean hit.

`stats.json` reports `clipped: 0.0` and `dark: 0.0` on every listed still and sheet. Exposure is stable. The smoke bot finished 180 s with `script_errors: 0`, `stuck_events: 0`, `first_kill_s: 3.77`, and `trip_median_s: 16.0`. The loop runs. The pictures of that loop are the problem.

## Ten worst remaining problems

1. **The swing never reads as a strike.** SPEC 12.2 asks for a windup, a fast strike, and a follow-through, seen ten thousand times. `mid_swing_1080x1920.png` holds the spear out to the hunter's right, away from the bear. `bear_hit_1080x1920.png` then plants the shaft through the bear's head. Cropped cells of `hunter_swing_1080x1920_sheet.png` repeat that: flash, spear in the skull, spear hanging, body unchanged. The spear mesh is a thin box `(0.08, 0.08, 0.70)` (`tools/blender/make_hunter.py:57-58`). The swing clip rotates the right arm and adds small spine, root, and leg offsets (`make_hunter.py:92-146`). Combat plays that 0.75 s clip across a 0.5 s interval (`src/systems/player_combat.gd:109-118`, `src/autoload/Config.gd:147-148`). From the game camera the result is a stick ticking beside a blob.

2. **The hit flash erases the bear, and the spear clips through the head.** On `mid_swing_1080x1920.png` a cream facet samples around `(176, 168, 157)`. On `bear_hit_1080x1920.png` the same region samples around `(238, 245, 250)`. Facets vanish. `stats.json` drops from 89 colours to 76. The overlay is unshaded white, alpha 0.64, emission 1.55 (`src/systems/bear.gd:161-171`, `Config.gd:135-137`). The staged hit still seeks clip time 0.34 and forces `take_hit` (`tools/shots/take_shots.gd:132-136`, `607-614`). A paying player would see a white cut-out with a stick through it.

3. **A kill drops two steaks and a flattening corpse.** SPEC 1 and SPEC 14 promise a burst and a meat fountain. Polar bears drop `polar_meat: 2` (`Config.gd:105`). Burst side speed is 1.4–2.0 (`Config.gd:167-168`, `src/systems/meat_pool.gd:160-173`). `meat_drop_1080x1920.png` shows those two steaks in a 102×93 px cluster. `bear_death_1080x1920_sheet.png` shows the body roll, flatten, and sink over 0.8 s (`src/systems/bear.gd:143-158`, `Config.gd:138`). After the body is gone, two steaks sit on empty snow and the hunter stands idle. The kill has no punch.

4. **The camera makes the hunt a small event in empty ground.** `Config.CAMERA` sits 7.0 m behind and 8.5 m up, pitch 50°, fov 55° (`Config.gd:27-32`, `src/ui/camera_rig.gd:107-113`). On `first_second_1080x1920.png` the hunter is about 143 px tall. On `mid_swing_1080x1920.png` the hunter-and-bear pair sits in a small island, and most of the frame is snow. SPEC 12.1 asks that the player be the first thing the eye finds. The blue parka is findable. The action around it is small enough that a thumb-length phone view would lose the swing.

5. **The starter stack is a stub, and the carry pose holds the spear like a baton.** Capacity starts at 5 (`Config.gd:159`). `stack_5_1080x1920.png` draws that pack as a 34×62 px pile on the hood. SPEC 6.5 calls the stack the star of the game. The first-minute pack is shorter than the hunter's hood. `carry_idle` and `carry_run` lift both arms and stick the spear out sideways (`make_hunter.py:155-171`, `scenes/player/player.gd:96-101`). The 18 and 50 towers are the spectacle. A new player lives with the stub.

6. **Pickup has no readable landing.** SPEC 14 asks for a piece that arcs up, lands on the stack, and squashes it. `meat_pickup_1080x1920.png` freezes one 51×34 px steak in the air (`take_shots.gd:182-184`, `672-680`). The back is empty. There is no pickup contact sheet, so the arc, the landing, and the squash (`src/systems/carry.gd:60-62`, `Config.gd:192-193`) are unverified in motion. The still shows a floating chop and a hunter with nothing on the back.

7. **Death is a flatten, and the hunter never reacts.** `make_bear.py:83-90` rolls the root 1.5 rad and lifts it 0.35. The sheet shows that roll, then a pancake, then empty snow. The hunter stays in the back-view idle, spear down. Combined with two steaks, the death beat is a body leaving the frame.

8. **Walking does not sell the trip.** SPEC 14 asks for footprints that fade and small snow puffs. `hunter_walk_1080x1920_sheet.png` keeps the hunter tiny; the leg cycle is almost invisible. `north_forest_1080x1920.png` and the walk sheet show dark round pellets. The footprint mesh is a flattened sphere, radius 0.11, height 0.05, colour `#6d8498` (`src/ui/snow_fx.gd:66-71`). Those marks read as droppings on ice. The 16 s bot trip is mostly this walk.

9. **Hit puffs disappear on the flashed bear and the snow.** Three puffs spawn at hit (`src/systems/bear_field.gd:51-72`) in `#f2f8fc` (`Config.gd:129`). On `bear_hit_1080x1920.png` the brightest puff is a 41×32 px blob on a near-white bear. SPEC 14 asks for a snow burst the eye can catch. This burst sits on the same value as the flash.

10. **The deposit still hides the fire, and the first-second frame hides the hunt.** SPEC 14 asks the fire to flare on deposit. `deposit.gd:92-93` calls `flare()`. `deposit_1080x1920.png` shows a 52×120 px flame behind a meat pile, with the pour column readable at 9/18. The flare is the camp payoff of carrying, and the still buries it. `first_second_1080x1920.png` spends the lower half on empty dirt. Six bears sit at the top. The missing guide arrow is a later phase; the empty yard is already in the picture a new player sees.

## What is already good enough to keep

- Exposure holds. Every `stats.json` entry has `clipped: 0.0` and `dark: 0.0`. Snow stays blue-grey. SPEC 4.4's white-rectangle failure is absent.
- The hunter's blue parka, the bears' cream fur, and the meat red all separate from the snow when the bear is not flashing.
- Stacks of 18 and 50 stay on screen, read as towers, and keep a readable FULL or count tag.
- `stack_sway_1080x1920_sheet.png` shows the tall tower leaning with the run. That is the one motion that already looks like the game SPEC 6.5 describes.
- The deposit pour is a readable column leaving the back, with a 9/18 tag.
- The smoke bot completed three minutes with no script errors, no stuck events, a first kill at 3.77 s, and a 16.0 s median trip. The rhythm in `smoke.json` sits inside the 15–30 s trip window in SPEC 6.2.
- Contact sheets exist for the swing, the walk, the death, and the stack sway, at both portrait sizes.

Those pieces are worth keeping. They do not make the hunt fun to watch.

## Verdict

The kill point asks whether hunting and carrying are fun to watch before the economy is built. The pictures show a small hunter, a stick that misses then clips, a bear that turns into a white cut-out, two steaks, and a starter pack that barely clears the hood. The bot can finish trips. A paying player watching those trips would see a dull core. Doubt means FAIL.

VERDICT: FAIL
