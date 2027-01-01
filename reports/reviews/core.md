# Core review (F3.5): is hunting and carrying fun to watch?

Reviewed commit `d540c97` (`wip(core): lift the camera and photograph the pickup arc [F3.5]`) on branch `cursor/bear-camp-complete-ea8f`. Scope: world, hunter, bears, combat, meat burst, pickup, carry stack, drop zone and the stand-in fire. Cooking, customers, cash, pads and workers are later phases. The green guide arrow and the pulsing joystick hand belong to F9.4 and were left out. The previous file at this path was treated as history only.

Hunting and carrying are dull. A stranger watching 60 seconds sees a long empty snow path, a hunter who swings at a gap, steaks that cover the fight, a short red chimney walking home past leftover meat, and a slow pour onto a tray that then burns the haul. The first kill lands at 5.90 s and the first FULL at 9.37 s, so the loop does start. After that the minute is mostly walking. I would not hand this core loop to a paying player today.

## What I reviewed and the evidence

I opened and looked at every PNG in `reports/shots/` (38 stills and contact sheets at 1080x1920 and 1080x2400) and read `reports/shots/stats.json`. I read `reports/bot/smoke.json`. I read the loop code in `src/autoload/Config.gd`, `src/systems/player_combat.gd`, `src/systems/bear.gd`, `src/systems/bear_field.gd`, `src/systems/meat_pool.gd`, `src/systems/carry.gd`, `src/systems/deposit.gd`, `src/systems/fire.gd`, `src/ui/camera_rig.gd`, `src/ui/feedback.gd`, `scenes/player/player.gd`, `tools/blender/make_hunter.py`, `tools/blender/make_meat.py`, `tools/blender/make_fire.py`, `tools/shots/take_shots.gd` and `tools/bot/run_bot.gd`.

Commands I ran myself:

- `godot --headless --path /workspace --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1` finished with exit 0. Output:

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

bot start mode=smoke seed=1 minutes=3.00
bot wrote res://reports/bot/smoke.json
```

The file reports `first_kill_s` 5.90, `trip_median_s` 13.63, `stuck_events` 0, `script_errors` 0, `elapsed_s` 180, `node_count` 587.

- Extra probe under `/tmp/critic-core-f35g/` only: a 60 s headless loop on the current commit. Output: `kills=14 first_kill=5.90 first_full=9.37 first_deposit=15.05 max_loose=9 leftover_home_max=8 walk_out=19.70 hunt=17.22 walk_home=20.68 deposit=2.35`. Median kill z was -26.92. Leftover steaks in the field after each FULL were 1, 2, 7, then 8.

Visual claims use the official stills. The 60-second timing uses the headless probe and the smoke bot.

## SPEC 17: a hard look at 60 seconds

SPEC 17 says to look hard at 60 seconds of play before building the economy, and that nothing later repairs a dull core. In those 60 seconds the hunter walked out for 19.70 s, hunted for 17.22 s, walked home for 20.68 s, and stood in the drop zone for 2.35 s. Walking is 40.38 s of the minute. Hunting is 17.22 s. The interesting beats (burst, pickup, stack, pour) are short, and they sit inside a commute across empty snow.

`first_second_1080x1920.png` and `first_second_1080x2400.png` show why. The hunter stands at the gate. Six cream bears sit as small blobs at the top of a long path. The lower half of the portrait frame is brown dirt and a beige circle. SPEC 6.3 wants three bears in view and first swings at 5 s. The first kill is at 5.90 s, but the walk to it is a long empty stretch. `bear_field_1080x1920.png` is the same picture from closer: a small hunter, a pale path, and bears that still read as distant lumps.

After the first trip the field is already a meat dump. `deposit_5_1080x1920.png` and `deposit_1080x1920.png` show leftover steaks on the snow path and even on the camp dirt while the hunter pours. A player who just filled the pack walks past steaks they cannot take. That is a chore, not a reward.

The trip median is 13.63 s. SPEC 6.2 asks for 15 to 30 s. The phase gate in `tools/gate.py:67` only asks for 12 to 45 s. `DECISIONS.md:142` records that field A was pushed to z -24 to -34 and the pour slowed to 3.2 s because the smoke trip median was 12.2 s. The field was stretched to satisfy a gate floor. The player pays for that with a longer walk, and the trip is still under 15 s.

Hunting and carrying are dull. The kill, the stack and the pour are not strong enough to carry a minute that is two-thirds walking.

## Ten worst problems

### 1. The minute is a walk across empty snow

**What.** Field A sits at z -24 to -34. SPEC 7 puts Field A at z -8 to -17. The drop zone is at (0, 0). Median kill z in the 60 s probe was -26.92. At 4.5 m/s that is about 27 m each way.

**Where.** `src/autoload/Config.gd:17`, `src/autoload/Config.gd:52`, `src/autoload/Config.gd:64-65`, `src/systems/bear_field.gd:25-26`, `src/systems/player_combat.gd:124-128`.

**Evidence.** 60 s probe: walk_out 19.70 s, hunt 17.22 s, walk_home 20.68 s, deposit 2.35 s. `first_second_1080x1920.png`, `first_second_1080x2400.png`, `bear_field_1080x1920.png`, `hunter_walk_1080x1920_sheet.png`. Smoke `trip_median_s` 13.63.

**Why a player would care.** Movement is the only verb (SPEC 6.1). If most of that movement is a featureless path, the game feels like waiting. SPEC 17 says a dull core cannot be repaired later.

### 2. Every full pack leaves meat behind, and the field fills with leftovers

**What.** A polar bear drops 2 steaks. The starting pack holds 5. Three kills make 6 steaks, so every trip leaves at least one steak on the snow. Leftovers stay 60 s (`Config.CARRY["lifetime"]`). After a few trips the field holds a pile of steaks the hunter walks past.

**Where.** `src/autoload/Config.gd:120`, `src/autoload/Config.gd:242`, `src/autoload/Config.gd:246`, `src/systems/carry.gd:77-78`, `src/systems/meat_pool.gd:221-246`.

**Evidence.** 60 s probe: leftover_after_full `[1, 2, 7, 8]`, leftover_home_max 8, max_loose 9, collected 20, deposits 15. `meat_pickup_1080x1920.png` shows steaks still on the snow beside the hunter. `stack_5_1080x1920.png` and `full_tag_1080x1920.png` show leftover steaks in the field while the pack is FULL. `deposit_5_1080x1920.png` and `deposit_1080x1920.png` show leftover steaks on the path and on the camp dirt.

**Why a player would care.** SPEC 6.5 says meat left behind stays when the pack is full. The numbers make that the normal case, not the rare case. The player sees wasted meat every trip. The hunt stops looking like a clean burst-and-collect and starts looking like litter.

### 3. The spear never reaches the bear

**What.** Combat starts at 3.20 m and hits out to 3.75 m. Bears stop 3.00 m from the hunter and keep a 2.20 m gap. The spear reach in the hunter model is 0.96 m. The slash crescent sits 2.20 m in front of the hunter. The hit lands in empty snow.

**Where.** `src/autoload/Config.gd:130`, `src/autoload/Config.gd:162`, `src/autoload/Config.gd:193-194`, `src/autoload/Config.gd:234`, `src/systems/player_combat.gd:51-52`, `src/systems/player_combat.gd:82-99`, `src/systems/bear.gd:112-123`, `src/systems/bear.gd:344-354`, `tools/blender/make_hunter.py:54`, `src/ui/feedback.gd:169`.

**Evidence.** `mid_swing_1080x1920.png` and `bear_hit_1080x1920.png` (and the 2400 pair) show a clear gap between the spear and the bear. Orange sparks and red health pips sit over the bear while the blade is nowhere near it. `hunter_swing_1080x1920_sheet.png` shows the same gap across the swing. SPEC 8.3 starts combat within 2.4 m and hits within 2.2 m. The current ranges were widened so a spaced pack can still be hit (`DECISIONS.md:137`).

**Why a player would care.** SPEC 12.2 says the swing is seen ten thousand times. A swing that does not touch the animal reads as a miss, even when the health pip drops. Hitting bears is the first pleasure of the loop. This version looks like poking air.

### 4. Pickup steaks cover the hunter and bury the fight

**What.** Flying steaks scale to 1.55 and arc 5.2 m high, with a 1.55 m side bow. During a real hunt the steaks fly over the hunter, hide the hood, and land on the stack while the hunter is still swinging.

**Where.** `src/autoload/Config.gd:260`, `src/autoload/Config.gd:300`, `src/autoload/Config.gd:303`, `src/systems/meat_pool.gd:64-73`, `src/systems/carry.gd:77-78`.

**Evidence.** `hunter_swing_1080x1920_sheet.png` and `hunter_swing_1080x2400_sheet.png`: in the first frames giant red steaks fly above the hunter; by frame 2 the stack is already growing over the hood; later frames show the hunter fighting with a 4-steak tower on the back while more steaks fly. `meat_pickup_1080x1920.png` was staged to wait until a steak is above 3 m and off the hunter (`tools/shots/take_shots.gd:90-92`, `src/systems/meat_pool.gd:201-211`). Even that still shows a steak at the hunter's feet, leftover steaks on the snow, and a flying steak that reads as a flat red oval.

**Why a player would care.** SPEC 14 wants the piece to arc up and land on the stack. The current arc is so large that it hides the hunter, who SPEC 12.1 says must be the first thing the eye finds. The fight and the pickup happen on top of each other, so neither reads.

### 5. The starting stack of 5 is a short rigid chimney

**What.** SPEC 6.5 says the stack is the star: one column, a slight random turn, sway that lags behind movement. At capacity 5 the tower is five steaks high. The official sway sheets are staged at 18 and 50, not at the stack the player actually carries in this phase.

**Where.** `src/autoload/Config.gd:268-278`, `src/systems/carry.gd:180-216`, `tools/shots/take_shots.gd:141-157`.

**Evidence.** `stack_5_1080x1920.png` and `stack_5_1080x2400.png` show a short, neat red cylinder sitting on the pack. `full_tag_1080x1920.png` shows the same short tower from the side. `stack_sway_1080x1920_sheet.png` is a capacity-18 tower; `stack_sway_50_1080x1920_sheet.png` is a 50 tower. Those tall stacks do lean. The level-0 stack a paying player would carry today does not look ridiculous, and the sway of five pieces is hard to see at this camera.

**Why a player would care.** The bait-ad promise is a ridiculous tower of meat. For the whole of phase 3 the player carries five steaks. If that tower is small and stiff, carrying is not fun to watch. The 18 and 50 stills are later upgrades.

### 6. The pour is a stall, and the stand-in fire deletes the haul

**What.** A full stack takes 3.2 s to pour. SPEC 6.6 asks pieces to leave from 0.08 s to 0.02 s apart. Until cooking exists, the fire burns one extra raw piece every 1.6 s and keeps 4 on the tray. Meat arrives, sits, and vanishes. It never becomes cooked meat.

**Where.** `src/autoload/Config.gd:321`, `src/autoload/Config.gd:332`, `src/systems/deposit.gd:52-58`, `src/systems/fire.gd:99-111`.

**Evidence.** 60 s probe: deposit 2.35 s across the minute, first deposit at 15.05 s. `deposit_5_1080x1920.png` shows the hunter in the ring with 2/5 still on the back, two steaks in the air, and a small tray. `deposit_1080x1920.png` shows a tall stack still on the back at 15/18, steaks flying, and leftover steaks on the path. The fire is a cone of orange over a stone ring. `tools/blender/make_fire.py:39` builds a tray, not the pan SPEC 12.2 names. `DECISIONS.md:142` slowed the pour so the trip median would rise.

**Why a player would care.** SPEC 6.6 says the rising pitch of the deposit ticks is half the pleasure. A 3.2 s standstill after a long walk is a wait. Watching the fire eat the meat the player just carried makes the trip feel pointless. Cooking is a later phase, but the stand-in fire is in this review's scope, and it currently spends the haul.

### 7. Meat reads as flat red lids, not steaks

**What.** The meat model is an 8-sided oval 0.18 m thick. From the game camera, loose steaks read as pink discs with a white rim. They do not read as thick cuts of meat.

**Where.** `tools/blender/make_meat.py:22-23`, `tools/blender/make_meat.py:42-43`, `src/autoload/Config.gd:256`.

**Evidence.** `meat_drop_1080x1920.png` and `meat_drop_1080x2400.png`: four steaks in the air are flat red ovals. `meat_pickup_1080x1920.png`: steaks on the snow are the same discs. `bear_death_1080x1920_sheet.png`: flying steaks look like lids. SPEC 12.2 asks for a thick steak with a pale rim, readable from 11 m. SPEC 12.1 colours are `#d8434e` and `#f6d9d2`; the model uses `(0.68, 0.07, 0.09)` and `(0.92, 0.70, 0.62)`.

**Why a player would care.** The burst is the payoff of the kill. If the meat looks like bottle caps, the fountain is a scatter of tokens. The stack then becomes a pile of the same tokens.

### 8. The FULL tag floats in empty sky, detached from the hunter

**What.** The carry tag is placed at least 3.3 m above the hunter's feet, plus a 1.2 m gap, and 0.55 m to the side. On a stack of 5 the tag already sits well above the tower. On a stack of 50 the tag sits in open sky above the treeline.

**Where.** `src/autoload/Config.gd:261`, `src/autoload/Config.gd:284`, `src/autoload/Config.gd:299`, `src/systems/carry.gd:106-113`.

**Evidence.** `full_tag_1080x1920.png`: FULL hangs in the snowfield above the hunter, with a large gap over the tower. `stack_50_1080x1920.png` and `stack_50_1080x2400.png`: FULL sits in the sky, far above the top steak. `stats.json` reports clipped 0.01119 on `stack_50_1080x1920.png` and 0.01398 on `stack_sway_50_1080x1920_sheet.png`. SPEC 6.5 wants a FULL tag that bobs over the player.

**Why a player would care.** The tag is the only text that tells the player the pack is full. If it floats in the sky, it does not belong to the hunter. On a phone the eye has to leave the character to read the state of the pack.

### 9. Death is a balloon and a white ring

**What.** Polar bears are drawn at 0.68 scale, then death pops the whole body by 0.78. A white ring of radius 2.2 m opens on the snow. The body then sinks. The death clip SPEC 6.4 names is not what the contact sheet shows.

**Where.** `src/autoload/Config.gd:138`, `src/autoload/Config.gd:171`, `src/autoload/Config.gd:183`, `src/autoload/Config.gd:228`, `src/systems/bear.gd:55`, `src/systems/bear.gd:266-273`, `src/ui/feedback.gd:75-82`.

**Evidence.** `bear_death_1080x1920_sheet.png` and `bear_death_1080x2400_sheet.png`: in the first row a bear swells to a huge cream mass, white rings dominate the snow, and steaks fly as lids. Later frames show the swollen body sinking. `bear_death_1080x1920.png` shows steaks in the air and a white puff where the bear was. `mid_swing` bears already look small next to the 1.6-scale hunter (`Config.PLAYER["visual_scale"]` at `src/autoload/Config.gd:21`).

**Why a player would care.** SPEC 6.4 wants a cartoon death: pop, meat flies out in an arc, the body sinks in 0.8 s. A bear that inflates and vanishes under a white hoop looks like a glitch. The kill is the beat the player came for.

### 10. The hunter is small, and the walk cycle barely reads

**What.** The camera sits 8.0 m behind and 6.6 m up, pitched 33 degrees, FOV 55. The hunter is scaled 1.6, but in the portrait frame the figure still occupies a small patch near the bottom. The walk contact sheet shows twelve frames in which the pose barely changes.

**Where.** `src/autoload/Config.gd:21`, `src/autoload/Config.gd:31-36`, `src/ui/camera_rig.gd:101-113`, `scenes/player/player.gd:61-62`.

**Evidence.** `first_second_1080x1920.png`: the hunter is a small blue figure at the gate; the eye goes to the fire, the dirt, and the empty path. `hunter_walk_1080x1920_sheet.png` and `hunter_walk_1080x2400_sheet.png`: the twelve frames look almost the same; the spear stays across the body; the legs change little. `north_forest_1080x1920.png`: the hunter can walk into the trees, and the bears sit at the bottom edge of the frame. SPEC 12.1: the player must be the first thing the eye finds in every screenshot. SPEC 16.3 asks the walk cycle to be checked on a 12-frame sheet.

**Why a player would care.** This is a third-person game. If the hero is small and the walk does not read, watching the hunter cross the snow is watching a token slide. Combined with problem 1, the commute has nothing to look at.

## What is not the reason for the verdict

The official stills render. Snow, pines, fence, hunter and fire are all on screen. `stats.json` reports dark 0.0 on every shot. The smoke bot finished 180 s with `stuck_events` 0 and `script_errors` 0. First kill at 5.90 s is close to the 5 s mark in SPEC 6.3. Those facts do not make the loop fun to watch.

Cooking, customers, cash, pads, workers, the green arrow and the pulsing hand were out of scope. Sound was not judged. A real phone was not used.

## Verdict

Hunting and carrying are dull. The minute is a walk, the spear misses the bear, leftovers pile up, the starting stack is a short chimney, and the fire burns the haul. Doubt means FAIL.

VERDICT: FAIL
