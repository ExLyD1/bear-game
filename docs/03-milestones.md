# 03 — Milestones

Eleven steps. Each ends with something runnable — from M0 onward, runnable **on the phone**.
One milestone = one fresh Claude Code session via `/milestone M<n>`. Never start the next one in
the same session. Never refactor a previous one.

**M1–M3 are the fun test.** If the loop is not fun by the end of M3, stop and fix feel; do not
build M4.

Each milestone lists: Goal · Agent builds · Human does (editor/phone) · Definition of Done ·
Not yet.

---

## M0 — Foundation + APK on device  ← current

### BEFORE you run `/milestone M0` (human, ~20 min)

The agent writes `.gd` files. It cannot create the Godot project, and its tests cannot run until
one exists. Do these four things first, or the session will fail at the test step:

1. Open Godot 4.7.2 → **Import** → select this folder → renderer **Mobile**. This creates
   `project.godot`. (Godot is happy importing a folder that already has files in it.)
2. AssetLib tab → search **gdUnit4** → Download → Install → Project → Project Settings →
   Plugins → enable it.
3. Put `godot` on the PATH **as a symlink, not a shell alias** — Claude Code runs non-interactive
   shells that never source `~/.zshrc`, so an alias is invisible to the agent:
   `sudo ln -sf "/FULL/PATH/TO/Godot.app/Contents/MacOS/Godot" /usr/local/bin/godot`
   Find the app first with `ls -d /Applications/*[Gg]odot* ~/Applications/*[Gg]odot* 2>/dev/null`.
   Verify: `godot --version` → `4.7.2.stable`.
4. Commit: `git add -A && git commit -m "chore: project scaffold and docs"`.

Then run `/milestone M0` in Claude Code.

**Goal.** A grey capsule moves with a virtual joystick, on the actual phone, at a stable 60 fps.

**Why first.** The Android toolchain (SDK versions, JDK 17, keystore, Gradle template, API 36,
16 KB alignment) is the single most likely thing to eat a weekend for a first-time engine user.
Find out now, with nothing to lose.

**Agent builds.**
- `src/autoload/Config.gd` with empty per-system sections (`PLAYER`, `CAMERA`, `BEARS`, `COMBAT`, `CARRY`, `COOKING`, `CUSTOMERS`, `WORKERS`, `PADS`, `SAVE`) and the M0 values: player speed, camera tilt/distance/lerp.
- `src/autoload/GameState.gd` skeleton with the save-model fields, typed, and `money_changed`-style emits stubbed.
- `src/autoload/Events.gd` with the full signal list from `docs/02-architecture.md` (declared, unused is fine).
- `src/autoload/SaveManager.gd` stub: `load()`, `save_now()`, no-op bodies with TODOs.
- `src/ui/camera_rig.gd`: fixed tilted follow camera (behind-above, lerped).
- `scenes/player/player.gd`: `CharacterBody3D` movement from the joystick vector, speed from `Config`.
- A `tests/test_smoke.gd` that boots the autoloads and asserts `Config` has the sections.
- Exact editor steps for the human (below), including registering the four autoloads.

**Human does.**
1. Install Godot 4.7.2, open it, *Import* this folder as a project (creates `project.godot`); choose the **Mobile** renderer.
2. Project Settings → Autoload: add the four scripts, in order `Config`, `Events`, `GameState`, `SaveManager`.
3. Build `scenes/main.tscn` (a `Node3D` with a large flat `StaticBody3D` floor + `DirectionalLight3D` + `WorldEnvironment`) and `scenes/player/player.tscn` (`CharacterBody3D` → `CollisionShape3D` capsule + `MeshInstance3D` capsule + `Camera3D` via the rig script). Add Godot 4.7's built-in `VirtualJoystick` node to a `CanvasLayer`. Set `main.tscn` as the main scene.
4. AssetLib → install **gdUnit4**, enable the plugin.
5. Android: install JDK 17 (Temurin) and Android Studio's SDK Manager → Platform 35, Build-Tools 35.0.1, NDK 28.1.13356709, cmdline-tools; point Godot's Editor Settings at the SDK. Generate a keystore (`keytool -genkey -v -keystore bearcamp.keystore -alias bearcamp -keyalg RSA -validity 10000`, alphanumeric password only). **Back it up.**
6. Project → Install Android Build Template. Export preset: Android, Gradle build on, `target_sdk` 36, debug APK → install on phone.
7. Open Play Console, pay the $25, start ID verification. Start a list of 15–18 testers.

**Definition of Done.** Capsule moves on the phone with the thumb, 60 fps, portrait, no errors in
the output panel. `godot --headless --path . --import` exits clean. Smoke test passes.

**Not yet.** Any gameplay. Any asset beyond primitives.

---

## M1 — Bears exist and die

**Goal.** Walk at a bear, it dies, it comes back.

**Agent builds.** `bear_field.gd` (pool of N bears per field, wander via random target lerp
inside field bounds, HP, flinch hook, death hook, respawn timer with a pre-spawn signal for the
cue) · `combat.gd` (proximity scan on a fixed interval from `Config.COMBAT.scan_interval`, AOE
radius, swing cadence; emits `bear_hit` / `bear_died`) · tests: 3 swings kill, AOE radius
inclusion/exclusion, respawn after timer · editor steps for the bear scene and field bounds.

**Human does.** Import the bear model + animations, set up an `AnimationTree` (idle/walk/
flinch/death), build `actors/bear.tscn`, mark two field areas with `Area3D` bounds, place them
outside a placeholder fence.

**DoD.** Clear a field of six bears using only the joystick; all respawn with the cue.

**Not yet.** Meat, UI, any damage to the player.

---

## M2 — Meat drops and collects

**Goal.** The pickup feels good on its own, before it means anything.

**Agent builds.** Meat pool; spawn on `bear_died` with an impulse pop (`RigidBody3D` briefly,
then frozen); walk-over collect radius; arc tween to the player; `carry.gd` count with capacity
enforced (over-capacity meat stays on the ground); tests for capacity and collect radius.

**Human does.** `pickups/meat.tscn` with the meat mesh, collision, and a `Timer` for freeze.

**DoD.** You want to collect meat even though it does nothing yet. If not, tune arc/sound/pop
before moving on.

**Not yet.** The back stack, money, deposits.

---

## M3 — Carry and deposit — the fun test (kill point)

**Goal.** The full 30-second loop, minus economy.

**Agent builds.** `carry_visual.gd` (pooled meshes on a bone attachment, indexed offsets);
deposit `Area3D` at the campfire draining one piece per `Config.CARRY.drain_interval` with a
tick; capacity pill in the HUD; tests: deposit drains exactly the count, visual count matches.

**Human does.** `camp/campfire.tscn` (logs primitive + `GPUParticles3D` fire + `OmniLight3D`
*without* shadows), the deposit area, the HUD scene with a capacity `Label`.

**DoD.** Someone who has never seen it plays for three minutes without asking what to do — and
does a fourth trip unprompted. Hand the phone to a friend; explain nothing.

**Not yet.** Money, pads, cooking. **Decision point.** Not fun here → fix feel, do not build M4.

---

## M4 — Money: cook and sell

**Goal.** The loop pays out.

**Agent builds.** `cooking.gd` (raw→cooked on `Config.COOKING.time_per_piece`, stock cap, emits
`cooked_ready`) · `customer_queue.gd` (spawn cadence, N queue slots, walk to slot, wait, take
one, pay `Config.CUSTOMERS.price`, leave; emits `customer_paid`) · `GameState.add_money` ·
`floating_text.gd` pooled `+$` labels · tests for cook timing, stock cap, queue slot assignment,
payout.

**Human does.** `camp/counter.tscn` with queue `Marker3D`s, `actors/customer.tscn` (recoloured
humanoid), rack meshes on the campfire that toggle visibility by stock.

**DoD.** Money rises purely from playing; the fire visibly bottlenecks when over-delivered; the
queue lengthens.

**Not yet.** Spending it.

---

## M5 — Buy pads

**Goal.** Money becomes visible change.

**Agent builds.** `buy_pad.gd` per `docs/02-architecture.md`; `Config.PADS` with ids, costs,
prerequisites; `GameState.purchase_pad`; reveal tween; pad price `Label3D`; tests: refuses at
cost−1, drains at the configured rate, prerequisite blocks, purchase emits once.

**Human does.** Place every pad and its hidden structure in `main.tscn`; set `pad_id` and
`structure` on each; pads: capacity ×2, walk speed, campfire #2, fence expansion #1.

**DoD.** Ten minutes of play buys four pads; the camp looks different at minute 10 than minute 1.

**Not yet.** Saving, workers.

---

## M6 — Saving and offline earnings

**Goal.** Progress survives; coming back is rewarding.

**Agent builds.** `SaveManager` for real: JSON to `user://`, autosave every
`Config.SAVE.interval_sec` and on app pause, rebuild from `owned_pads` on load, offline earnings
from `last_seen_unix` capped at `Config.SAVE.offline_cap_sec`, migration by `version`;
`ui/offline_earnings.gd` claim screen; tests: round-trip every field, migration from v0, offline
maths for a faked timestamp.

**Human does.** `ui/offline_earnings.tscn` with a reserved (hidden) slot for a "double it" button.

**DoD.** Force-kill from the task switcher, reopen: everything restored, plus a claim screen if
you waited.

**Not yet.** Cloud save, the ad button.

---

## M7 — Workers

**Goal.** The camp runs without you.

**Agent builds.** `worker.gd` state machines — **hauler first** (kill sites → fire, reusing
`carry_visual.gd`), then hunter (patrol field, kill on contact) at `Config.WORKERS.rate_ratio`
(~0.4); bought via pads; counts persisted; tests: hauler picks up and deposits, hunter kill rate
is below player rate, worker count round-trips through save.

**Human does.** `actors/worker.tscn` (blue parka recolour), worker hut structure + pads.

**DoD.** Stand still for a minute; money still rises — slowly enough that you would rather play.

**Not yet.** Worker upgrades, a third worker type.

---

## M8 — Feel pass

**Goal.** Make it look like the ad.

**Agent builds.** `feedback.gd`: hit-pause (≤0.08 s), subtle camera shake, hit flash, particles,
sound with pitch variation, haptics (`Input.vibrate_handheld`), pad-purchase flourish, stack
drain tick. All cosmetic, all driven by `Events`.

**Human does.** Lighting/atmosphere, LightmapGI bake, warm inside / cold outside, campfire smoke,
sound sourcing, real bear animations if placeholders remain.

**DoD.** A 15-second screen recording is something you would post.

**Not yet.** Ads, store listing.

---

## M9 — Mobile hardening

**Goal.** Runs well on a cheap phone and does not cook it.

**What.** Profile on a mid-range device. 60 fps cap, one shadow light, bake the rest, MultiMesh
props, ETC2. UI safe areas and notch, 20:9 and 16:9, back-button handling, pause on background,
audio ducking. `mobile-guard` reviews everything.

**DoD.** Twenty minutes on a mid-range phone at 60 fps, warm not hot, UI uncut on 20:9.

**Not yet.** Nothing new. This milestone adds no features on purpose.

---

## M10 — Launch

**Goal.** It is on the Play Store.

**What.** AdMob via the Poing Studios plugin — rewarded only (double offline earnings; 2× meat
for 60 s) · minimal analytics: ~8 JSON events to our own endpoint · store listing, screenshots,
privacy policy URL, Data safety form · closed testing track with the 12 testers → production.

**DoD.** A stranger installs from the Play Store, and our analytics show how long they played.
