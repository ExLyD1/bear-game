# Bear Camp — Claude Code project rules

Read this file fully before touching anything. Then read `PLAN.md`.
Deeper context lives in `docs/` — read the file relevant to the task, not all of them.

## What this is

A 3D low-poly **arcade-idle** mobile game for Android, built in **Godot 4.7.2 / GDScript**,
by one developer with heavy Claude Code assistance. It is the playable version of the
"Whiteout Survival" bait ads: walk into bears → they drop meat → meat stacks on your back →
drop it at a campfire → sell cooked meat to customers → stand on buy pads to expand the camp →
hire workers so the camp runs without you. Single-player, fully local, real Play Store launch.

The design is finished and lives in `docs/01-game-design.md`. Do not redesign it. Build it.

## Current milestone

**M0 — Foundation + APK on device.** See `docs/03-milestones.md` for scope and Definition of Done.
Only work on the current milestone. Never start the next one. Never refactor a previous one.

## Hard rules (these override anything else you would normally do)

1. **Every tunable number lives in `src/autoload/Config.gd`.** Zero magic numbers in systems.
   Capacity, costs, HP, timers, speeds, rates, radii — all Config. No exceptions.
2. **Agents never create or edit `.tscn` / `.tres` / `.import` files.** Scene structure is built
   by the human in the Godot editor. If you need a node, a scene, or an exported property wired,
   STOP and write the exact editor steps for the human instead. (LLM-authored scenes break
   `uid://` references and silently lose links. This rule exists because of real losses.)
3. **Systems talk only through the `Events` signal bus** (`src/autoload/Events.gd`).
   No cross-system `get_node()`. No system holds a reference to another system.
4. **Only `GameState` mutates game data.** Systems call `GameState` methods; they never write its
   fields directly.
5. **Pool anything that spawns during gameplay** (bears, meat, floating labels, particles).
   No `instantiate()` in a per-frame, per-kill or per-pickup path.
6. **Static typing everywhere.** `var x: float`, `func f() -> void`, typed arrays.
7. **Mobile first.** One shadow-casting `DirectionalLight3D`, no alpha-blended overlays,
   no per-frame allocation, touch targets ≥ 48 dp, anchors/containers not pixel positions.
8. **No new addons, plugins, or dependencies without asking.** gdUnit4 is the only test framework.
9. **Write a gdUnit4 test in the same session as the feature**, run it headless, and paste the
   real command and output. Do not claim success you did not observe.
10. **Scope discipline.** Do exactly what the milestone asks. List anything you added beyond it
    and remove it before finishing. Do not "improve" unrelated code.

## Conventions

- Godot 4.7.2, GDScript, **Mobile** renderer. No C#.
- Files `snake_case.gd`, classes `PascalCase` via `class_name`, signals `snake_case` past tense
  (`bear_died`, `meat_collected`), constants `UPPER_SNAKE`.
- One system per file in `src/systems/`. One scene script per scene in `scenes/`.
- Autoloads (exactly four): `Config`, `GameState`, `Events`, `SaveManager`.
- Tests in `tests/` mirroring `src/`. Run: `godot --headless --path . -s addons/gdUnit4/bin/GdUnitCmdTool.gd --add tests/ --ignoreHeadlessMode` (see `docs/02-architecture.md` for details).
- Save file: `user://save.json`, versioned. Persist pad ids and scalars, never scene state.
- Ukrainian or English in chat is fine; **code, comments and commits are English.**

## Workflow

- One milestone = one Claude Code session, started fresh. Use `/milestone M<n>`.
- Specialist subagents live in `.claude/agents/`: `gd-system`, `gd-ui`, `loop-auditor`,
  `mobile-guard`. Delegate by ownership (logic / presentation / numbers / platform), never by feature.
- Before finishing any session: re-read every file you changed, list anything out of scope,
  remove it, then give the human numbered test steps (editor first, then phone).

## Verification you can actually do

- Headless unit/scene tests via gdUnit4 (has a scene runner, simulated input, orphan-node detection).
- `godot --headless --path . --import` to validate the project imports without errors.
- You cannot judge game feel, framerate on a phone, or visual correctness. Say so; do not guess.

## Paths and people

- Project root: `/Users/oleksandr_yakhnii/Data/work-projects/bear-camp`
- Developer: Oleksandr (frontend/TypeScript background, first game engine). Explain Godot concepts
  briefly the first time they appear in a session; do not lecture.
