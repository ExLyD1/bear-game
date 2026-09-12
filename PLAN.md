# Bear Camp — Plan

Short orientation for every session. Details are in `docs/`. This file is the index and the
status board; keep it current.

## One-paragraph concept

An arcade-idle game in the style of mobile bait ads (My Mini Mart, My Perfect Hotel, Pro Builder),
skinned as a snow hunting camp. The player is one person with a spear. Bears outside the fence are
resource nodes, not enemies: walk near one and you auto-attack, it drops meat, the meat stacks
visibly on your back, you drop it at a campfire, it cooks, customers queue and pay, and money is
spent by standing on buy pads that reveal new structures and push the fence outward. Eventually you
hire a hauler and a hunter and the camp runs without you — that moment is the game's emotional peak.

**Movement is the only verb.** Everything fires on proximity. Nothing needs a tutorial.

## Non-negotiable design targets

- One round trip (bears → fire → pad) is **25–40 seconds** at minute 1, 10 and 25. This is the spine.
- **Two currencies only:** raw meat (physical, on your back, capacity-capped) and money (an int).
- Capacity starts at **5** and is the first and most-bought upgrade. It is the pacing dial.
- Workers run at **~40% of player rate**. Hauler is unlocked before hunter. Every automation opens a new bottleneck.
- The camp must look visibly different every ~90 seconds of play.
- Bears are harmless in the MVP. No player damage, no death.
- Base is pre-placed and pad-unlocked. No freeform building.
- First mobile session must reward the player within 5 seconds; every return session within 90 (offline earnings).

## Stack

Godot 4.7.2 · GDScript · Mobile renderer · Android (AAB, Play Store) · gdUnit4 tests · Claude Code with specialist subagents.

## Documents

| File | Read when |
|---|---|
| `docs/01-game-design.md` | Designing or balancing anything. Fantasy, loop, economy, progression, workers, customers, base, visual progression, risks. |
| `docs/02-architecture.md` | Writing any code. Folder tree, autoloads, signal bus, save model, performance rules, the `.tscn` rule, test commands. |
| `docs/03-milestones.md` | Starting a milestone. Goal, agent tasks, human tasks, Definition of Done, what NOT to build yet. |
| `docs/04-assets.md` | Adding models, animations, sound or VFX. Sources, licences, the feel budget. |
| `docs/05-shipping.md` | Anything touching Android export, Play Console, ads or analytics. |
| `docs/06-agent-workflow.md` | Running sessions, using subagents, what parallelizes and what does not. |

## Deferred items (raised and deliberately not built)

Recorded so they are decisions, not forgotten bugs. Each names the milestone that should own it.

| Item | Raised | Do at | Why not now |
|---|---|---|---|
| `Config.CAMERA` has no `fov` — FOV lives in `player.tscn` at 75, so the editor silently co-owns framing that Config claims. A real hard-rule-1 violation. | M0 | **M1** | Framing should be tuned against a real bear field, not an empty plane. Add `fov` to Config and have `camera_rig.gd` write it. |
| Movement is bound to `ui_left/right/up/down`. Once the HUD has focusable `Button`s, the joystick will move UI focus under the player's thumb. | M0 | **M1** | Fix is dedicated `move_*` actions in the InputMap + the four constants in `player.gd` + the VirtualJoystick node's action properties. Cheap at M1 start; a confusing debugging session if left to M8. |
| `GameState._apply_defaults()` runs in `_init()`, depending on `Config` being registered first. Correct today, but a wrong autoload order fails at construction with only a logcat line. | M0 | **M6** | Moving it to `_ready()` would change what the 16 direct-instantiation tests observe. Revisit when SaveManager owns the boot path. |
| Mobile settings not yet tuned: `scaling_3d/scale` (3D renders at full native res), `directional_shadow/size.mobile` (2048), `msaa_3d`, 60 fps cap on 90/120 Hz panels, app icon. | M0 | **M9** | M9 is the hardening milestone and needs a real device to measure against. |

## Milestone status

| # | Name | Status |
|---|---|---|
| M0 | Foundation + APK on device | **current** — code verified (31/31, import clean), scenes built, capsule moves on desktop with keys + joystick. Android export outstanding. |
| M1 | Bears exist and die | todo |
| M2 | Meat drops and collects | todo |
| M3 | Carry and deposit — the fun test (kill point) | todo |
| M4 | Money: cook and sell | todo |
| M5 | Buy pads | todo |
| M6 | Saving and offline earnings | todo |
| M7 | Workers | todo |
| M8 | Feel pass | todo |
| M9 | Mobile hardening | todo |
| M10 | Launch | todo |

Update the row and the "Current milestone" line in `CLAUDE.md` when a milestone is accepted by the human.

## Parallel track (not code) — start now

Google Play personal account: $25 + ID verification (1–7 days), then **12 testers opted in for
14 continuous days** before production access. 3–5 weeks calendar time, runs alongside M0–M9.
Details in `docs/05-shipping.md`.

## Decisions log

- 2026-09-09 — Concept fixed from Whiteout Survival ad screenshots; two currencies; bears harmless; pad-unlocked base.
- 2026-09-11 — Platform changed from Roblox to native Android. Engine: Godot 4.7.2 (over Unity) for text-based scenes and free tooling. GDScript over C#. Real Play Store launch is the goal. Art: 3D low-poly matching the ads.
- 2026-09-11 — Rule adopted: agents write `.gd`, human builds `.tscn` in the editor.
- 2026-09-11 — Tooling: Claude Code CLI in VS Code with the Pixel Agents extension for session visibility; gdUnit4 for headless verification.

## Open questions

- Weekly time budget (assumed: evenings/weekends alongside FHWN + Connected).
- Test device: is there a mid-range Android phone available besides the main one? (M9 needs one.)
- Final game name ("Bear Camp" is a placeholder; decide before the Play listing, not before M0).
