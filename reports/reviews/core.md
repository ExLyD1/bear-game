# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `d4cbc2e` (`wip(core): keep a 50-piece tower inside the portrait frame [F3.5]`) on branch `cursor/bear-camp-complete-ea8f`. Scope: 60 seconds of hunting and carrying. World, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and the stand-in fire. Cooking, customers, cash, pads, workers, the green guide arrow and the pulsing joystick hand are later features and were left out. Sound was not judged. There is no phone.

Hunting and carrying are dull. A stranger watching 60 seconds sees a long empty snow path, a hunter who holds a pole over a pack of grey lumps, two pink discs that cover the kill, a short chimney walking home, and a one-second dump onto a tray. The first kill lands at 5.45 s and the first FULL at 11.95 s, so the loop does start. After that the minute is mostly walking, and the beats that should be fun to watch do not read from the game camera. I would not hand this core loop to a paying player today.

## What I reviewed and the evidence

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400). I read `reports/shots/stats.json` and `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/bear_field.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `src/systems/steak.gd`, `src/ui/camera_rig.gd`, `src/ui/feedback.gd`, `src/ui/snow_fx.gd`, `scenes/player/player.gd`, `tools/blender/make_hunter.py`, `tools/blender/make_bear.py`, `tools/blender/make_meat.py`, `tools/blender/make_fire.py`, `tools/shots/take_shots.gd` and `tools/bot/run_bot.gd`.

Commands I ran myself:

- `godot --headless --path /workspace --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

bot start mode=smoke seed=1 minutes=3.00
bot wrote res://reports/bot/smoke.json
```

The file reports `first_kill_s` 5.45, `trip_median_s` 15.37, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180, `node_count` 587.

- Extra probe under `reports/` only: a 60 s headless loop on the current commit, driven like the smoke bot. Output:

```
probe start
kills=9 first_kill=5.45 first_full=11.95 first_deposit=17.27 swings=18 deposits=15
walk_out=17.95 hunt=20.93 walk_home=14.93 deposit=1.10 other=5.10
max_loose=2 leftover_home_max=1 leftover_end=0 kill_z_median=-23.75 carried_end=3
```

Visual claims use the official stills. The 60-second timing uses the headless probe and the smoke bot. `stats.json` reports `dark` 0.0 on every picture and `clipped` at most 4e-05. Distinct colours after the 4-bit reduction sit between 100 and 162. The pictures are not a white rectangle. They are still a pale field with small figures.

## SPEC 17: a hard look at 60 seconds

SPEC 17 says to look hard at 60 seconds of play before building the economy, and that nothing later repairs a dull core. In those 60 seconds the hunter walked out for 17.95 s, hunted for 20.93 s, walked home for 14.93 s, stood in the drop zone for 1.10 s, and spent 5.10 s on other movement. Walking is 32.88 s of the minute. Hunting is 20.93 s. The pour is 1.10 s. The interesting beats (burst, pickup, stack, pour) are short, and they sit inside a commute across empty snow.

`first_second_1080x1920.png` and `first_second_1080x2400.png` show why. The hunter stands at the gate. Six cream bears sit as small blobs at the top of a long path. The lower half of the portrait frame is brown dirt and a beige circle. SPEC 6.3 wants three bears in view and first swings at 5 s. The first kill is at 5.45 s, but the walk to it is a long empty stretch. `bear_field_1080x1920.png` is the same picture from closer: a small hunter, a pale path, and bears that still read as distant lumps. Median kill z in the 60 s probe was -23.75. SPEC 7 puts Field A at z -8 to -17. `Config.MAP` now holds `field_a_min_z` -32.0 and `field_a_max_z` -22.0. `DECISIONS.md` records that the field was pushed north so the smoke trip median would clear a gate floor. The player pays for that with a longer walk.

The trip median is 15.37 s. SPEC 6.2 asks for 15 to 30 s for the whole game, including cash. This core trip already sits on the floor, and it gets there by stretching the empty path.

Hunting and carrying are dull. The kill, the stack and the pour are not strong enough to carry a minute that is more than half walking.

## Ten worst problems

### 1. The minute is a commute across empty snow

What: More than half of the first 60 seconds is walking to a far field and walking home. The hunt itself is a short stop.

Where: `Config.MAP` field A z -32 to -22; player start z -4.4; `first_second_*.png`; `bear_field_*.png`; `hunter_walk_*_sheet.png`.

Evidence: The 60 s probe reports `walk_out=17.95 hunt=20.93 walk_home=14.93 deposit=1.10`. Median kill z was -23.75. SPEC 7 starts Field A at z -8 to -17. `first_second_1080x1920.png` shows the hunter at the gate and six bears as small blobs at the far end of a pale path. `hunter_walk_1080x1920_sheet.png` is twelve frames of the same small figure on the same empty path. `DECISIONS.md` line 118 says field A sits at z -22 to -32 because a closer field made the smoke trip 9 s and the phase gate needs at least 12 s.

Why a player would care: SPEC 6.1 says movement is the only verb, and SPEC 6.2 says one trip takes 15 to 30 seconds. A trip that spends most of its time on a blank path feels like waiting. Watching that path is dull. Later cash and pads cannot make the walk shorter if the field stays this far north.

### 2. The swing does not land on the bear

What: The strike that SPEC 12.2 says is seen ten thousand times does not read as a hit. The spear stands up like a staff, then lies across the hunter, and the blade misses the body the damage is applied to.

Where: `mid_swing_*.png`; `bear_hit_*.png`; `hunter_swing_*_sheet.png`; `tools/blender/make_hunter.py` KEYS; `src/systems/player_combat.gd`; `Config.COMBAT`.

Evidence: `take_shots.gd` waits `damage_at` after the first swing, then saves `mid_swing`. In `mid_swing_1080x1920.png` the spear is a vertical pole behind the hunter's hood. The nearest bear stands to the left of the hunter. The blade is in the air above the pack. In `bear_hit_1080x1920.png` the spear is a horizontal bar through the hunter's head and the bear's back, with a small red flash on the bear. `hunter_swing_1080x1920_sheet.png` shows the same sequence: pole up, pole across, then a dead bear. `make_hunter.py` KEYS put contact at clip time 0.29 with spear yaw -48 and pitch 28. `Config.COMBAT` uses `swing_interval` 0.62, `start_range` 2.55 and `hit_radius` 3.20. SPEC 8.3 asks for 0.5 s, 2.4 m and 2.2 m. The reach was widened so a spaced pack can still be hit. The picture still shows a miss.

Why a player would care: Automatic swings are the whole fight. If the blade does not meet the bear, the hit flash and the health pips are the only proof that anything happened. A player watching the hunt sees a hunter waving a stick beside animals that flinch for no visible reason.

### 3. A kill drops two pink discs that cover the fight

What: Polar bears drop two pieces. The burst is two pink ovals. They sit on the hunter, on the corpse and on the next bear. There is no fountain a stranger can read as meat flying out.

Where: `meat_drop_*.png`; `bear_death_*.png`; `bear_death_*_sheet.png`; `src/systems/meat_pool.gd`; `Config.CARRY`; `Config.BEARS["polar_meat"]`.

Evidence: `meat_drop_1080x1920.png` shows two pink discs, one on the hunter's hood and one on a bear's back. The dying bear is a low lump under the hunter. `bear_death_1080x1920.png` shows one pink blob on the hunter's left shoulder. The death sheet starts with a pink disc already on the snow, then more discs appear on the hunter and the bears. SPEC 6.4 asks for meat that flies out in an arc. SPEC 8.3 asks for a pop of 2.5 to 4 m/s up and 1 to 2 m/s sideways. `Config.CARRY` uses `pop_up_min` 10.0, `pop_up_max` 11.0, `burst_off` 1.75 and `land_beside` 1.05. The code aims the pieces beside the hunter. The stills show them covering the hunter.

Why a player would care: The burst is the reward for the kill. Two discs stuck to the hunter look like a glitch. A player cannot see the bear die, cannot see meat leave the body, and cannot tell the drop from a hit spark.

### 4. Pickup is a pink lid stuck to a bear, not meat flying to the back

What: The pickup still does not show a steak arcing onto the stack. It shows a pink oval on a bear's head and another at the hunter's hip.

Where: `meat_pickup_*.png`; `src/systems/meat_pool.gd` `_fly` path; `Config.CARRY["flight"]`, `flight_arc`, `flight_side`.

Evidence: `take_shots.gd` waits until `readable_flight()` is true, then saves `meat_pickup`. `readable_flight()` only asks for a steak above 2.3 m and more than 0.50 m off the hunter. In `meat_pickup_1080x1920.png` one pink disc sits on the left bear's head. A second disc sits against the hunter's right hip, overlapping the next bear. The stack is not visible. SPEC 8.3 asks for a 0.22 s flight. `Config.CARRY["flight"]` is 0.62. `flight_arc` is 3.4 and `flight_side` is 1.85, so the piece bows far off the hunter. The still caught a disc on a bear, not a piece landing on the pack.

Why a player would care: SPEC 6.5 says meat flies to the player when within 1.6 m. That flight is the beat between the kill and the tower. If the piece reads as a lid on a bear, the player does not see the pack fill. The hunt becomes a series of pink stickers.

### 5. The stack is a pink chimney of discs, and the pale rim does not read

What: The tower on the back is the star of the game. In the stills it is a column of flat pink discs. The thick steak and pale rim from SPEC 12.2 do not show from the game camera.

Where: `stack_5_*.png`; `stack_18_*.png`; `stack_50_*.png`; `full_tag_*.png`; `tools/blender/make_meat.py`; `src/systems/carry.gd`; `Config.CARRY["stack_scale"]`, `stack_piece_h`, `stack_side`.

Evidence: `make_meat.py` builds a slab with a pale rim. `stack_5_1080x1920.png` shows five pink bands with thin pale lines, sitting as a chimney behind the hunter's hood. `stack_18_1080x1920.png` and `stack_50_1080x1920.png` show the same chimney, taller, with the hunter reduced to a blue blob at the base. `full_tag_1080x1920.png` shows the same five discs while three bears crowd the hunter. `carry.gd` draws stack pieces at `stack_scale` 1.42, offsets the tower `stack_side` 0.72 m, and squashes pieces above `stack_chunky` 6 to `stack_thin` 0.62. Loose steaks use `rest_tilt` -1.05 so the rim faces the camera. The stack pieces stay flat.

Why a player would care: SPEC 6.5 says the stack is the star, one column, a slight random turn per piece. A player who cannot see steaks cannot see the haul grow. The walk home is a pink pole. The ad fantasy is a ridiculous tower of meat. This is a candy cane.

### 6. A tall tower shrinks the hunter until the player is no longer the first thing the eye finds

What: SPEC 12.1 says the player must be the first thing the eye finds in every screenshot. At 18 and 50 pieces the tower owns the frame and the hunter is a small mark at the bottom.

Where: `stack_18_*.png`; `stack_50_*.png`; `stack_sway_*_sheet.png`; `stack_sway_50_*_sheet.png`; `src/ui/camera_rig.gd`; `Config.CAMERA["stack_zoom"]`.

Evidence: `stack_50_1080x1920.png` puts the FULL tag at the top edge and the hunter as a small blue figure at the bottom of a tower that fills the portrait. `stack_18_1080x1920.png` is the same picture with a shorter chimney. The sway sheets crop around the hunter, and even there the tower is the subject. Commit `d4cbc2e` raised `stack_zoom` to 0.28 so a 50-piece tower and FULL stay on 1080x1920. The tower stays on screen. The hunter does not stay the first thing the eye finds. SPEC 7 asks the camera to glide out by up to 15% as the stack grows. The current zoom is 28%.

Why a player would care: The player steers a hunter. If the camera pulls back until the hunter is a speck, the player loses the body they are moving, the bears they are walking toward, and the path home. A tall stack should feel absurd. It should not hide the game.

### 7. The stack leans as one rigid pole

What: SPEC 6.5 asks for a spring: the higher the piece, the more it lags behind movement, and the tower wobbles when the hunter stops. The sway sheets show a stiff chimney that tips as one piece.

Where: `stack_sway_1080x1920_sheet.png`; `stack_sway_1080x2400_sheet.png`; `stack_sway_50_*_sheet.png`; `src/systems/carry.gd` `_slot` and `_update_stack`.

Evidence: The 18-piece sway sheet is twelve frames of a hunter running right, then stopping. The tower leans left as a straight column in the first row, then stands up. Individual discs do not lag behind the ones below them. The 50-piece sheet is the same rigid lean, taller. `carry.gd` keeps one `_lean` vector and offsets each slot by `_lean * bend`. There is one spring for the whole tower. SPEC 6.5 asks for per-piece lag.

Why a player would care: The walk home is half the trip. The only thing to watch on that walk is the tower. A rigid pole tipping left is not fun to watch. A springy stack is the idle spectacle of this genre. Without it the commute in problem 1 has nothing on screen.

### 8. The pour is a one-second dump, and the fire is a tray of discs

What: Standing in the drop zone should pour the stack one piece at a time, speeding up, with pieces arcing into the fire. The 60 s probe spent 1.10 s depositing. The stills show pink discs on a wooden tray beside orange cones.

Where: `deposit_5_*.png`; `deposit_*.png`; `src/systems/deposit.gd`; `src/systems/fire.gd`; `Config.COOKING`.

Evidence: The 60 s probe reports `deposit=1.10` and `deposits=15`. `deposit_5_1080x1920.png` shows the hunter in the beige ring, tag `2/5`, a short stack, and pink discs on the tray and on the snow path. `deposit_1080x1920.png` shows tag `9/18`, a tall chimney still on the back, and discs flying toward a tray that already holds a pile. SPEC 6.6 asks the pour to speed up from 0.08 s to 0.02 s per piece. `Config.COOKING["deposit_total"]` is 0.8 s for a full stack. `fire.gd` draws four unshaded cones as the flame. The fire model has logs, stones and a tray, but the stills read as a yellow triangle and a stack of lids. SPEC 6.6 also says the rising pitch of the ticks is half the pleasure. Sound is out of scope. The picture still has to carry the pour. It does not.

Why a player would care: Coming home with a full pack is the payoff of the hunt. A one-second dump onto a tray of discs feels like dropping inventory into a bin. The player does not get a show, and the next trip starts at once.

### 9. The opening frame is a dirt yard and distant blobs

What: The first second should put the hunter in a world a stranger can read. The stills show a small hunter at a gate, a brown empty camp, and six bears too far away to hunt.

Where: `first_second_*.png`; `deposit_5_*.png`; `Config.MAP["player_start"]`; `Config.BEARS["field_a_count"]`; `tools/build/build_main.gd`.

Evidence: `first_second_1080x1920.png` and `first_second_1080x2400.png` put the hunter in the middle, facing away, spear held as a walking stick. Six bears stand in two loose groups at the top. The camp is a brown rectangle with a fire, a tray and a beige ring. SPEC 6.3 wants three bears in view. SPEC 7 starts the player at (0, -3). `Config.MAP["player_start"]` is `(0.0, 0.0, -4.4)`. SPEC 12.1 asks for warm light and warm colours inside the fence. The camp dirt is a flat brown. The hunter is clear of the snow, but the eye also finds the fire and the empty yard. `stats.json` gives `first_second_1080x1920.png` 118 colours. The picture is readable. It is not a hunt.

Why a player would care: The first second decides whether a stranger keeps watching. A dirt yard and distant lumps do not say "walk up and hit those bears." The player sees a long path and a camp with nothing in it. The guide arrow is a later feature. The empty opening is already here.

### 10. Health pips, a held spear and a crowded pack make the fight look like a debug overlay

What: Every hurt bear wears a red-and-grey pip bar. The hunter walks with the spear as a stick. Three bears crowd the hunter at FULL. The fight is cluttered, and the hunter is hard to pick out of the pack.

Where: `bear_hit_*.png`; `meat_drop_*.png`; `full_tag_*.png`; `hunter_walk_*_sheet.png`; `src/ui/feedback.gd` `_draw_pips`; `src/systems/player_combat.gd` `_meat_waiting` and `_meat_budget`; `Config.BEARS["player_gap"]`.

Evidence: `bear_hit_1080x1920.png`, `meat_drop_1080x1920.png` and `full_tag_1080x1920.png` all show a floating bar of red and dark squares over a bear. `feedback.gd` draws those pips with `no_depth_test`. SPEC 11 lists the world labels: capacity tag, floating cash, pad prices, queue bubbles, guide arrow. Health pips are not on that list. `full_tag_1080x1920.png` shows the hunter facing the camera, spear across the body, three bears pressed against the coat, and a pink chimney behind the hood. `hunter_walk_1080x1920_sheet.png` shows the spear held as a diagonal stick for all twelve frames. `player_combat.gd` holds the next swing while meat within `collect_hold` 4.0 m can still fit, and it leaves a bear standing when a kill would spill more than one steak. The 60 s probe counted 18 swings and 9 kills. The fight stutters, then the pack closes in.

Why a player would care: SPEC 6.4 says bears never hurt anyone and the death stays a cartoon. Pip bars make the hunt look like a combat HUD. A spear used as a walking stick makes the hunter look like a hiker. A pack pressed against the coat hides the swing, the burst and the pickup. The player cannot watch the hunt because the hunt is a pile of bodies, bars and discs.

## Verdict

Hunting and carrying are dull. The 60-second loop starts, the bot does not get stuck, and the pictures are not a white rectangle. The minute is still a walk to a far field, a swing that does not land, a kill that drops two discs, a pickup that covers the fight, a chimney that does not sway like meat, and a pour that lasts about a second. Doubt means FAIL.

VERDICT: FAIL
