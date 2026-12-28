# F3.5 core review — hunting and carrying

Independent critic review for the phase‑3 kill point (SPEC §17). Scope: whether hunting and carrying are fun **to watch**, using contact sheets, bot rhythm, stills, stats, and the listed gameplay code. Missing phase‑4 economy, sound, and guide arrow are noted where relevant but are **not** automatic fail reasons for this gate.

---

## 1. What the pictures show

**Opening and field (`first_second_1080x1920.png`, `bear_field_1080x1920.png`, `north_forest_1080x1920.png`)**  
Portrait tilted camera over flat snow, pine wall, pale hills. A small blue hunter with an oversized brown spear stands among several cream low‑poly bears. In `first_second` the eye lands on the bear cluster as much as on the player. `bear_field` frames a face‑to‑face standoff: the spear tip intersects the bear’s head. `north_forest` is a walk shot with grey footprint stamps trailing hunter and bear—readable movement, weak “target” clarity.

**Combat stills and swing sheet (`mid_swing_1080x1920.png`, `bear_hit_1080x1920.png`, `hunter_swing_1080x1920_sheet.png`)**  
`mid_swing` and `bear_hit` read as the hunter poking a bear with a wide plank held across the body, not a committed strike. The bear shows a white flash in the hit still (overlay in `bear.gd`), with tiny ground marks but no obvious snow burst at combat scale. The twelve‑frame `hunter_swing` sheet shows the hunter orbiting a mostly idle bear: the spear changes angle frame to frame, passes through the bear mesh in multiple cells, and the body pose barely moves—more “prop wiggle” than windup → strike → follow‑through (SPEC §12.2).

**Death and loot (`bear_death_1080x1920.png`, `bear_death_1080x1920_sheet.png`, `meat_drop_1080x1920.png`, `meat_pickup_1080x1920.png`)**  
The death sheet is the strongest hunting moment: hit flash, bear sinking, two red meat steaks arcing up and settling, then magnet flight toward the hunter. `bear_death` still: flattened bear, steaks on snow, spear dropped awkwardly beside the player. `meat_drop` and `meat_pickup` show readable steak silhouettes; pickup captures one steak mid‑arc while the hunter still presents as “guy with log.”

**Carry tower and sway (`full_tag_1080x1920.png`, `stack_5_1080x1920.png`, `stack_18_1080x1920.png`, `stack_50_1080x1920.png`, `stack_sway_1080x1920_sheet.png`)**  
Stack shots stage the hunter facing north so the tower rises behind the parka: five steaks with bobbing **FULL** label, then exaggerated height at 18 and 50 capacity with the label pinned to the top—this matches the “ridiculous tower” brief (SPEC §6.5). `stack_50` is genuinely tall on screen. The sway contact sheet shows strafe movement with the stack lagging and leaning hard (approaching 45° in several frames): motion is visible and spring‑driven (`carry.gd`), but at the extreme it reads like elastic bending more than weighted comedy.

**Walk sheet and camp deposit (`hunter_walk_1080x1920_sheet.png`, `deposit_1080x1920.png`)**  
Walk cycle is a simple trudge past trees and bears; spears stay glued to the rig. `deposit_1080x1920.png` shows the fenced camp, fire pit, drop disc, **3/5** tag, and steaks arcing toward the fire—deposit logic is visible even though this frame is mid‑pour, not a full empty‑stack beat.

**Stats (`reports/shots/stats.json`)**  
All listed 1080×1920 assets report `clipped: 0.0`, `dark: 0.0`, and modest `colors` (85–170)—no blown highlights or crushed blacks; the problem is composition and motion, not exposure.

**Bot smoke (`reports/bot/smoke.json`)**  
Three‑minute smoke: `first_kill_s` ≈ 3.78, `trip_median_s` ≈ 16.82 (inside SPEC §6.2’s 15–30 s band), `stuck_events: 0`, `script_errors: 0`. Rhythm is viable for an idle bot; it does not prove the loop is visually exciting.

---

## 2. Ten worst remaining problems

| # | Problem | Evidence | Severity |
|---|---------|----------|----------|
| 1 | **Swing does not read as a strike at game scale.** Windup/strike/follow‑through are lost; the weapon reads as a static beam poking the bear. | `hunter_swing_1080x1920_sheet.png`, `mid_swing_1080x1920.png`, `tools/blender/make_hunter.py` (`swing()`), `player_combat.gd` (`_play_swing` speed‑matches clip to 0.5 s interval) | **Serious** — SPEC §12.2 says this animation is seen ten thousand times. |
| 2 | **Weapon–target clipping in combat stills.** The spear/plank intersects bear geometry instead of selling contact. | `bear_hit_1080x1920.png`, `mid_swing_1080x1920.png`, multiple frames of `hunter_swing_1080x1920_sheet.png` | **Serious** — breaks cartoon readability. |
| 3 | **Hunter silhouette is dominated by the spear, not the parka/hat.** Hunting shots look like “log delivery,” not “lone hunter.” | `bear_field_1080x1920.png`, `bear_hit_1080x1920.png`, `make_hunter.py` (spear `box` 2.05 m long on arm bone) | **Serious** — fights SPEC §12.1 (“player must be the first thing the eye finds”). |
| 4 | **Player does not consistently win the frame against bears and snow.** Cream bears on `#b9cfe0` snow compete for attention; hunter is small in frame center. | `first_second_1080x1920.png`, `bear_field_1080x1920.png`, SPEC §12.1 palette table | **Serious** for ad‑style clarity. |
| 5 | **Hit/death “feel” is mostly code‑only; almost nothing cinematic in stills.** Bear-only micro‑freeze and squash exist (`bear.gd`, `Config.BEARS`), camera gets a 0.05 m Z nudge (`camera_rig.gd`), but no vibration, no global beat, no audible layer (`src/` has no audio hooks). SPEC §14 table is largely unimplemented. | `bear_hit_1080x1920.png` vs `bear.gd` / `camera_rig.gd`; grep shows no `Audio`/`sfx` under `src/` | **Serious for watchability** (minor as a phase‑9 schedule item if motion carried the scene—it does not). |
| 6 | **Combat facing snaps instantly to the target.** No blend while moving; contributes to stiff contact sheets. | `player_combat.gd` `_face_target` sets `rotation.y` in one step | **Moderate** |
| 7 | **Stack sway at full load can look like a physics glitch, not charming weight.** | `stack_sway_1080x1920_sheet.png` extreme lean; `carry.gd` `stack_lean` 0.5, `stack_spring` 11 | **Moderate** — motion exists but is not yet “funny tall tower”; it is “rubbery column.” |
| 8 | **Carry clips (`carry_idle` / `carry_run`) barely change the silhouette.** Spear pose overrides the fantasy of hauling; stacks are separate meshes behind the body (`carry.gd` `_stack_side` 0.85 m on +X). | `hunter_walk_1080x1920_sheet.png` with tower shots; `make_hunter.py` `carry_run` | **Moderate** |
| 9 | **Death pop reads in the sheet but flat stills are limp.** Sink animation works in sequence; single frames show a pancake bear and dropped spear. | `bear_death_1080x1920.png` vs `bear_death_1080x1920_sheet.png`; `bear.gd` `_step_death` | **Moderate** |
| 10 | **Deposit hero frame is mid‑state.** Good arcs, but **3/5** and partial stack undercut the “pour the tower into the fire” money shot SPEC §6.6 describes. | `deposit_1080x1920.png`; `take_shots.gd` `_stage_deposit` / `_pour_peak` timing | **Minor** for F3.5 (deposit exists; framing/timing weak). |

---

## 3. What is already good enough to keep

- **Bot loop metrics** for phase 3: ~3.8 s to first kill, ~17 s median trip, zero stuck events (`reports/bot/smoke.json`) — the machine can hunt and return without hanging.
- **Meat burst → settle → magnet pickup** pipeline: bouncing steaks, arc to stack target (`meat_pool.gd`, `carry.gd`), illustrated clearly on `bear_death_1080x1920_sheet.png` and `meat_pickup_1080x1920.png`.
- **Visible stack as inventory**: per‑piece column up to 20 drawn, compression above that, **FULL** bob label (`stack_5` / `stack_18` / `stack_50`, `full_tag_1080x1920.png`, `Config.CARRY` stack keys).
- **Spring‑based stack lag** when strafing (`stack_sway_1080x1920_sheet.png`, `carry.gd` `_update_stack`) — keep the system; tune presentation.
- **Bear hit flash, squash, death sink, respawn puff pool** (`bear.gd`, `bear_field.gd`) — correct primitives; need stronger framing and presentation layers.
- **Deposit zone pouring** with arcing pieces and fire flare hook (`deposit.gd`, `deposit_1080x1920.png`).
- **Fixed tilt camera** with stack pull‑back (`camera_rig.gd`, `Config.CAMERA.stack_zoom`) — framing is stable for portrait.
- **Screenshot hygiene**: no clipped/dark frames in `stats.json` for 1080×1920 set.

---

## 4. Verdict

Hunting, as shown in the swing contact sheet and combat stills, is not fun to watch yet: it looks stiff, clipped, and weapon‑led rather than satisfying automatic smashing. Carrying is closer—the tower, **FULL** tag, and sway sheet deliver a share of the bait‑ad fantasy—but the loop’s front half is the hook, and that front half is still dull. Per SPEC §17 kill point, that is not a core to stack cooking and cash on.

VERDICT: FAIL