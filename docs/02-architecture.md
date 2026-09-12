# 02 — Architecture

Godot 4.7.2 · GDScript · Mobile renderer · single-player · fully local · no framework.

## Why these choices (for a first-time engine user)

- **GDScript, not C#.** C# Android export works but is second-class (separate export templates,
  NativeAOT friction, another class of build failures). For ~50 simple NPCs the language is
  irrelevant — draw calls and shadows are the cost, not script. GDScript is closer to TypeScript
  than C# is and has no compile step.
- **Mobile renderer.** Forward+ is desktop in practice; Compatibility is the low-end fallback.
  Mobile has no SDFGI/VoxelGI — we bake with LightmapGI, which suits a static camp anyway.
- **No server.** Nothing to secure, no authority model, no exploit surface. A local save that a
  determined user could edit is acceptable for this game.

## Folder tree

```
res://
  project.godot
  scenes/
    main.tscn                  root: world + camp + hud
    player/player.tscn
    actors/bear.tscn
    actors/worker.tscn
    actors/customer.tscn
    pickups/meat.tscn
    camp/buy_pad.tscn
    camp/campfire.tscn
    camp/counter.tscn
    ui/hud.tscn
    ui/offline_earnings.tscn
  src/
    autoload/
      Config.gd                EVERY tunable number. Constants only. No logic.
      GameState.gd             live game data; the only thing that mutates it; emits on change
      Events.gd                global signal bus
      SaveManager.gd           user://save.json, autosave, offline earnings
    systems/
      combat.gd                proximity scan, swing cadence, AOE resolve
      carry.gd                 carried count, capacity, deposit
      bear_field.gd            pooling, wander, HP, death, respawn
      cooking.gd               raw->cooked timers, rack stock
      customer_queue.gd        spawn cadence, queue slots, purchase, payout
      worker.gd                hauler / hunter state machines
      buy_pad.gd               drain-while-standing, reveal, persist
    ui/
      hud.gd  carry_visual.gd  feedback.gd  floating_text.gd  camera_rig.gd
  tests/                       gdUnit4, mirrors src/
  assets/
    models/  materials/  textures/  sfx/  fonts/
  addons/
    gdUnit4/                   the only allowed addon (installed by the human)
  export_presets.cfg
```

Keep `.godot/` out of git. Each git worktree gets its own import cache — expect a slow first run.

## The four autoloads

| Autoload | Owns | Never does |
|---|---|---|
| `Config` | Every number: capacity curve, pad costs, bear HP, swing cadence, cook time, worker rates, respawn timers, radii, speeds. Grouped in `const` dictionaries per system. | Logic. Reading other nodes. |
| `GameState` | money, capacity, walk_speed, owned_pads, workers, cooked_stock, stats. Public methods (`add_money`, `spend`, `purchase_pad`, …) that validate and emit. | Rendering. Knowing about scenes. |
| `Events` | Signals only: `bear_hit(bear, pos)`, `bear_died(pos)`, `meat_spawned(meat)`, `meat_collected(count)`, `meat_deposited(count)`, `money_changed(value)`, `capacity_changed(cur, max)`, `pad_entered(id, cost)`, `pad_left(id)`, `pad_purchased(id)`, `cooked_ready(stock)`, `customer_paid(amount, pos)`, `worker_hired(kind)`. | Holding state. |
| `SaveManager` | Load on boot, autosave on a timer and on `NOTIFICATION_APPLICATION_PAUSED` (Android kills apps without warning — save on pause, not on quit), offline-earnings calculation, schema migration by `version`. | Being called from gameplay code except `save_now()`. |

Rule: systems read `Config`, call `GameState`, emit/listen on `Events`. Nothing else crosses a
system boundary.

## Save model (`user://save.json`)

```json
{
  "version": 1,
  "money": 0,
  "capacity": 5,
  "walk_speed": 4.5,
  "owned_pads": [],
  "workers": {"hunter": 0, "hauler": 0},
  "cooked_stock": 0,
  "global_multiplier": 1.0,
  "last_seen_unix": 0,
  "stats": {"bears_killed": 0, "meat_sold": 0, "playtime_sec": 0}
}
```

Persist **pad ids and scalars, never scene state**. Rebuild the camp from `owned_pads` on load.
`version` exists from day one so a migration is possible when the economy changes.
`global_multiplier` is the reserved slot for prestige (post-MVP).

## Carry stack

`carry.gd` owns the authoritative count. `carry_visual.gd` renders it: a pool of meat meshes on a
`BoneAttachment3D` (back/spine), positioned by index (`index * Config.CARRY.piece_height`, slight
random yaw), shown/hidden rather than created/freed. Haulers reuse the exact same visual script.

## Buy pads

`buy_pad.gd` on an `Area3D`. Exported: `pad_id: String`, `structure: NodePath` (hidden node to
reveal), `prerequisite_pad: String`. Cost comes from `Config.PADS[pad_id]`, never from the scene.
While the player stays inside: drain `Config.PADS.drain_per_sec` from money into the pad's
progress; on full → `GameState.purchase_pad(id)` → `Events.pad_purchased` → reveal with a
scale-in tween. Progress persists in memory only; leaving the pad keeps partial progress for the
session (feels fair), but only fully bought pads are saved.

## Performance rules (decided now, not debugged later)

- Exactly **one shadow-casting `DirectionalLight3D`**. Everything else unshadowed.
- **LightmapGI** for the static camp. No SDFGI/VoxelGI (unavailable on Mobile anyway).
- **One material, one atlas texture, vertex colours** for the low-poly set → a handful of draw calls.
- `MultiMeshInstance3D` for repeated props (trees, rocks, fence posts).
- **No alpha-blended overlays.** Overdraw kills tile-based GPUs. Alpha-scissor only if unavoidable.
- **ETC2** texture compression as baseline; ASTC only if we drop pre-Vulkan devices.
- **Object pools** for bears, meat, floating labels, particles.
- **Stagger NPC ticks**: process ¼ of NPCs per physics frame.
- 60 fps cap and 60 Hz physics, both set in `project.godot` (NOT mirrored in `Config.gd` —
  Godot owns them). Dropping physics to 30 Hz is a battery option to evaluate at M9, not a
  default: without interpolation it introduces movement jitter that would corrupt the M3 feel test.
- Profile with the Monitors tab before optimizing anything.

## The `.tscn` rule

Agents write `.gd`. The human builds `.tscn` in the editor. Reasons: `uid://` references must
match `.uid` sidecars and LLMs reliably fabricate them; default values are stripped on save so
hand-authored scenes never diff cleanly; comments are stripped. If an agent needs a scene
change, it writes the exact editor steps for the human. Scripts may build *dynamic* content at
runtime (pools, procedural placement) freely — that is GDScript, not a scene file.

## Tests (gdUnit4)

Install once (human): AssetLib → gdUnit4 → enable plugin. Tests in `tests/`, named
`test_<system>.gd`, extending `GdUnitTestSuite`.

Run headless from the project root:

```
godot --headless --path . -s addons/gdUnit4/bin/GdUnitCmdTool.gd --add tests/ --ignoreHeadlessMode
```

Import check (do this before any export and after adding assets):

```
godot --headless --path . --import
```

Known headless gotchas: a spurious non-zero exit on `--import --quit` exists in some versions;
long headless runs with a main scene loaded can stall after ~30–60 s. Keep agent-run tests short
and unit/scene-shaped. Never ask for a 10-minute automated playthrough.

What tests *can* prove: 3 swings kill a bear; AOE hits inside radius only; capacity blocks the
6th pickup; deposit drains exactly the carried count; a pad refuses at cost−1; save/load
round-trips every field; offline earnings for a faked timestamp; no orphan nodes after 100
spawn/despawn cycles. What tests cannot prove: feel, framerate on a phone, visual correctness.

## Android export (summary — full detail in `docs/05-shipping.md`)

JDK 17 · Android SDK (Platform 35+, Build-Tools 35, NDK r28b, cmdline-tools) · keystore backed
up · "Use Gradle Build" on · AAB for Play, APK for sideload · `target_sdk` = 36 · every bundled
`.so` 16 KB-aligned. Keystore credentials go in env vars (`GODOT_ANDROID_KEYSTORE_*`), never in
`export_presets.cfg`.
