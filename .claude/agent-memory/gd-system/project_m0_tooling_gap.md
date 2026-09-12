---
name: m0-tooling-gap
description: During M0 the godot binary is not on PATH and no autoloads are registered in project.godot — verify before running or trusting any test command
metadata:
  type: project
---

Status checked 2026-09-12 (M0 Foundation), re-verified later the same day:

- `project.godot` exists (Mobile renderer, portrait 1080x1920).
- `addons/gdUnit4/` **now exists** — this part of the earlier note is obsolete.
- `project.godot` still has **no `[autoload]` section**: `Config`, `Events`, `GameState`,
  `SaveManager` are not registered.
- `godot` is **not on PATH** (Godot 4.7 is installed but runs from a macOS App
  Translocation path), so the headless test command cannot be executed by an agent.

**Why:** M0 is written source-first; the human imports the project and registers the
autoloads in the editor (see `docs/03-milestones.md` M0 "Human does").

**How to apply:** Before running `godot --headless ... GdUnitCmdTool.gd`, check
`which godot` and `grep autoload project.godot`. If either is missing, do not attempt
the run — paste the exact command for the human and say plainly that nothing was
executed. Any script referencing the `Config` / `Events` / `GameState` globals
(`src/autoload/GameState.gd`, the GameState and SaveManager blocks of
`tests/test_smoke.gd`) will not parse until the autoloads are registered, which blocks
the whole suite. Re-verify rather than trusting this memory; delete it once both
checks pass. See also [[config-engine-settings-excluded]].
