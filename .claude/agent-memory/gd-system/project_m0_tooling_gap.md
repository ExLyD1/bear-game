---
name: m0-tooling-gap
description: During M0 the Godot binary and addons/gdUnit4 are still missing and no autoloads are registered in project.godot — verify before running or trusting any test command
metadata:
  type: project
---

Status checked 2026-09-12 (M0 Foundation):

- `project.godot` **now exists** (Mobile renderer, portrait 1080x1920) — this part of
  the earlier note is obsolete.
- It still has **no `[autoload]` section**: `Config`, `Events`, `GameState`,
  `SaveManager` are not registered.
- `godot` is still not on PATH and `addons/gdUnit4/` still does not exist.

**Why:** M0 is written source-first; the human imports the project, installs gdUnit4
and registers the autoloads in the editor (see `docs/03-milestones.md` M0 "Human does").

**How to apply:** Before running `godot --headless ... GdUnitCmdTool.gd`, check
`which godot`, `ls addons/gdUnit4` and `grep autoload project.godot`. If any is
missing, do not attempt the run — paste the exact command for the human and say
plainly that nothing was executed. Note that any script referencing the `Config` /
`Events` globals (e.g. `src/autoload/GameState.gd`) will not even parse until the
autoloads are registered, which also blocks `tests/test_smoke.gd`. Re-verify rather
than trusting this memory; delete it once all three checks pass.
