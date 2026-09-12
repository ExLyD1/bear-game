---
name: camera-axis-convention
description: Bear Camp world-axis convention for the follow camera, and a stale comment in Config.CAMERA.distance_behind that says the opposite
metadata:
  type: project
---

Screen-up on the joystick is world **-Z** (scenes/player/player.gd maps `input.y` straight to
`direction.z`). So "behind the player" for the fixed camera is world **+Z**, and `src/ui/camera_rig.gd`
places the camera at `target.global_position + Vector3(0, height, +distance_behind)` with yaw 0
(a Godot camera looks down its own -Z, so it ends up looking at the player).

The comment on `Config.CAMERA["distance_behind"]` says "horizontal offset behind the player on -Z".
That comment is wrong/misleading; the value itself is positive and correct. Config is owned by
loop-auditor / gd-system, so gd-ui must not edit it — report the comment instead.

**Why:** an agent trusting that comment would negate the offset and put the camera in front of
the player, which looks almost-right in a screenshot and is easy to miss.

**How to apply:** when touching camera framing, carry/stack placement, or anything that reasons
about "in front of" vs "behind" the player, use -Z = forward, +Z = behind. Do not silently fix
Config comments.
