---
name: config-engine-settings-excluded
description: Config.gd deliberately omits engine-level settings (max_fps, physics_ticks_per_second) — they live in Project Settings, not Config
metadata:
  type: project
---

`src/autoload/Config.gd` holds only numbers that GDScript systems read. The two engine-level
performance numbers from `docs/02-architecture.md` — `Engine.max_fps = 60` and
`physics_ticks_per_second = 30` — were deliberately left out at M0 and belong in
`project.godot` (Application -> Run -> Max FPS, Physics -> Common -> Physics Ticks per Second).

**Why:** Godot reads both from Project Settings itself. Mirroring them in Config would create two
sources of truth and a value that nothing reads. Proposed to the human at M0; flag if rejected.

**How to apply:** Do not "fix" their absence by adding an ENGINE/PERFORMANCE section to Config.
If a system needs to know the physics tick rate, read `Engine.physics_ticks_per_second`.
