# Bear Camp: full build specification

Version 1.0, 28 December 2026. Written for Grok Build as orchestrator, with no human in the loop.

This document wins over every older document in the repository. `docs/01` to `docs/06`, `PLAN.md` and
`CLAUDE.md` were written for a workflow where a person clicked in the editor and approved milestones.
Read them for background. Where they disagree with this file, this file is right.

| Section | Read it when |
|---|---|
| 1 to 5 | Every session: the goal, the rules, the team, proven facts, the toolchain |
| 6 to 8 | Working on design, the map or numbers |
| 9 to 10 | Writing gameplay or save code |
| 11 to 14 | Making UI, art, sound or effects |
| 15 to 16 | Checking performance and quality |
| 17 | Starting or ending a phase |
| 18 to 19 | Building for the phone and finishing |
| 20 to 22 | You have spare capacity, you are stuck, or you are done |

---

## 1. The goal

Build a complete, polished, single-player 3D game that the owner installs on a phone and plays from the first
second to the end of its content, without help.

The game is the one that mobile "bait ads" show and never deliver. You are a lone hunter in a snowfield. You walk
up to bears and hit them automatically. They burst into meat. The meat stacks into a ridiculous tower on your back.
You carry it to your camp, it cooks, customers queue and pay, cash piles up, and you spend it by standing on marked
ground. The camp grows, then you hire people, and it starts to run without you.

**The owner's words, condensed:** walk into bears, automatic area attack, meat drops, walk over it to collect, meat
visibly piles up on the player's back, bring it to a point, build and expand the base, automate bear killing, hire
workers, NPC customers buy the meat, money unlocks more. Third-person, tilted camera, extremely simple controls.
Few things done very well beats many things done adequately.

### 1.1 Definition of done

All of these are true:

1. `python3 tools/gate.py final` exits with 0.
2. `dist/bear-camp.apk` exists, is signed with a debug key, and installs on a 64-bit ARM Android phone.
3. A new player goes from first launch to the Hunting Lodge (the last building) in 45 to 100 minutes of play, and can
   then move to a new valley and continue.
4. Every feature in `PROGRESS.md` is ticked, and each has its own commit.
5. Four independent reviews (design, visual, performance, code) end with `VERDICT: PASS`.
6. `REPORT.md` tells the owner, in simple language, what was built, how to install it, and what could not be checked.

### 1.2 Not part of this build

Ads, in-app purchases, analytics, accounts, cloud saves, leaderboards, multiplayer, the Play Store listing and
release signing. They need the owner's accounts. Do not add placeholders, buttons or SDKs for them.

---

## 2. Rules of work

### 2.1 Autonomy

- **Never ask the owner anything.** No one is reading. A question is a stall.
- When something is unclear, choose what best serves section 1, write one line in `DECISIONS.md`
  (`date, decision, reason`), and go on.
- When something is missing, make it: write the tool, generate the model, synthesise the sound.
- You may change any design detail in sections 6 to 14 if a test, a screenshot or a review shows a better answer. Log it.
  You may not change section 1, section 2, the gate, or the number of quality checks.
- Nothing is ever left as "steps for the human". The old rule that only the human edits scenes is cancelled (4.2).

### 2.2 Commit every finished feature

Commit when a **feature** is finished, not when a milestone or phase is finished.

- A feature is one line in `PROGRESS.md`, such as `F2.3`. One feature, one commit, at least.
- Large features may have several commits. Each must leave the game working.
- The order is always: build, test, `gate.py fast` is green, tick the box and update "Next step", then commit all of it together.
- Message format: `feat(scope): what the player or project gained [F2.3]`. Use `fix`, `test`, `perf`, `art`, `audio`, `docs`,
  `chore` or `refactor` where they fit better. The ID in square brackets is required; the gate looks for it.
- Found a bug in an earlier feature? Commit the fix separately: `fix(carry): stack no longer clips the fence [F3.2]`.
- Never bundle two features in one commit. Never commit a red gate. Never commit secrets, `.toolchain/`, or `dist/`.
- Never rewrite history, never force-push, never `git reset --hard`.
- **On the owner's Mac:** stay on the current branch and never push.
- **In a cloud session:** the machine disappears afterwards, so push after every feature. Use the branch the session gave you, or create
  `autobuild`. Never push to `main` directly. If the session offers a pull request, keep one open and up to date. A later session
  must first check whether that branch has newer work than `main`, and continue from it.
- At the end of each phase, add a tag: `git tag phase-2`.

### 2.3 Boundaries

On the owner's Mac you are on a personal computer with other projects on it, so these limits matter. In a cloud machine you may also use
`sudo apt-get` for packages and write anywhere outside the repository that a tool needs. Everything else below applies in both places.

- Read and write only inside this repository, plus: Godot's own folder `~/Library/Application Support/Godot`, and the
  caches that tools create by themselves (`~/.gradle`, `~/.android`, `~/.cache`).
- Everything you install goes into `.toolchain/` inside the repository. No `sudo`. No Homebrew changes. No edits to shell profiles.
- Do not open, list or copy other projects, documents, photos, mail, browser data or keys.
- Do not send anything anywhere. The network is for downloading tools and openly licensed assets.
- Do not sign in to anything, and do not spend money.

### 2.4 Honesty

- "Done" means you saw it work. Paste real command output in the feature's evidence, never a guess.
- Do not edit `tools/gate.py` or `tools/grok-loop.sh`, except to fix a proven bug in them, in its own commit with the
  evidence in `DECISIONS.md`. Making a check looser so that work passes is forbidden.
- Do not delete, skip or empty a test to get green. When behaviour changes on purpose, rewrite the test in the same commit.
- A subagent's claim is not evidence. Re-run the command yourself.
- Things you cannot check (fun, how it feels in the hand, heat on a real phone) go in `REPORT.md` as unchecked.

### 2.5 Originality

The reference ads belong to another game. Take the genre, never the identity. No names, logos, characters, UI art, icons
or files from any existing game. The game's name is **Bear Camp**. All art is generated here or openly licensed, and every
third-party file gets a row in `assets/LICENSES.md` on the day it is added. Accept only CC0, or MIT and OFL for code and fonts.

---

## 3. The team

You are the orchestrator. Grok Build allows one level of subagents: a subagent cannot start its own. So all delegation
comes from you.

Definitions are in `.grok/agents/`. If a type does not load, use `general-purpose` and paste the file's text into the task.

| Agent | Owns | Writes files |
|---|---|---|
| `gameplay` | One system in `src/systems/` or `src/autoload/`, with its tests | Yes |
| `world` | Scene builders in `tools/build/`, map, lighting, `scenes/` | Yes |
| `artist` | `tools/blender/`, `assets/models/`, icon, materials | Yes |
| `interface` | `src/ui/`, HUD, feedback, `tools/audio/`, `assets/sfx/` | Yes |
| `playtester` | `tools/bot/`, runs the bot, reads its reports, looks at screenshots | Only bot and reports |
| `critic` | Reviews with fresh eyes. Never fixes. Never reviews its own work | Only `reports/reviews/` |

### 3.1 How to delegate

- Give each task: the feature ID, the sections of this file to read, the exact files it may touch, the interface it must
  honour (function names, signals, `Config` keys), and the command that proves it works.
- Run agents in parallel only when their file lists do not overlap. Safe pairs: `artist` with `gameplay`, `interface`
  (audio) with `world`. Never two agents in `Config.gd`, `Events.gd` or the same scene at once. Three at a time is plenty.
- Before parallel work, add the shared `Config` keys and `Events` signals yourself, so everyone builds on the same contract.
- Subagents do not commit. You check, you tick, you commit.
- Subagents may start in the background by default. **Collect every result before the session ends**, or the work is lost.
- Small feature? Do it yourself. Delegation costs time.

### 3.2 Memory between sessions

A session can end at any moment: a usage limit, a full context, a crash. The next one starts knowing only the files.

- `PROGRESS.md`: feature boxes, plus "Next step", which must always be precise enough to act on.
- `DECISIONS.md`: choices and reasons. Read it before you reverse something.
- `BLOCKERS.md`: what is stuck, what was tried, the fallback used.
- Git history: what actually happened. Trust it over the files if they disagree.

Keep commands under ten minutes. Start longer ones in the background, write to a log, and check the log.

---

## 4. Proven facts

Tested on 28 December 2026 with Godot 4.7.2 against this repository. Build on them; do not spend time rediscovering them.

### 4.1 The game can be played by a program, very fast

- `godot --headless --path . --fixed-fps 60 -s script.gd` runs as fast as the processor allows. Ten minutes of game time
  in the current scene took five seconds. Physics steps stay at 1/60 s, so results match real play.
- **Do not use `Engine.time_scale` to speed up tests.** At 8x the physics step became 0.133 s, which makes fast things pass
  through each other and gives false results.
- `Input.action_press("move_up", 0.7)` works headless and keeps the analogue strength. Simulated touch events do not reach
  the game headless, so test the touch joystick in a windowed run.
- In a `-s` script, wait one `process_frame` before touching autoloads or scenes. `quit(3)` returns exit code 3.

### 4.2 Scenes can be built by script, with correct references

Hand-written `.tscn` text breaks easily because of invented `uid://` references. The solution: a script creates the nodes
in memory, and **Godot writes the file**. This was tested and the result loads cleanly.

- Builders live in `tools/build/build_<scene>.gd`, extend `SceneTree`, and run with `godot --headless --path . -s ...`.
- Create nodes, set `owner` on every descendant to the root (stop at instanced scenes: set the owner of the instance itself,
  not of its children), then `PackedScene.pack(root)` and `ResourceSaver.save(...)`. Check that both return `OK`.
- Builders are the source of truth. To change a scene, change the builder and run it again. Running it twice must give the same scene.
- Export every node reference a script needs, and set it in the builder. Scripts call `push_error` when a required reference is missing.
- Never edit `.tscn`, `.tres`, `.import` or `.uid` by hand. Small edits to `project.godot` as text are fine.
- **The Godot editor must be closed during the run.** It overwrites `project.godot`. If `pgrep -x Godot` finds a process you
  did not start, note it in `BLOCKERS.md` and keep to files the editor does not save.

### 4.3 Models and animations can be generated

`tools/blender/make_bear.py` builds a rigged polar bear of about 1,200 triangles with four clips (`idle`, `walk`, `flinch`,
`death`), exports a `.glb`, and Godot imports it with a working `AnimationPlayer`. It uses Blender as a Python package: `bpy`
5.3.1, which needs Python 3.13 and has a build for Apple Silicon. The method: join simple blobs, give each blob one bone,
then set keyframes with sine waves. Use it for every character.

No free, openly licensed, animated bear turned up in the search done for this spec. Do not spend time looking for one.

### 4.4 Snow turns into a white rectangle very easily

White floor, white bears and a normal sun gave a picture with nothing visible in it. These values gave clear shapes and soft
blue shadows. Start here, then tune from screenshots:

| Setting | Value |
|---|---|
| Sun energy, colour, rotation | 0.70, `#fff1dc`, (-50, -35, 0) |
| Ambient source, colour, energy | Colour, `#a9c8f0`, 0.40 |
| Tonemap | Linear |
| Ground colour | `#b9cfe0`, never brighter |
| Bear fur (linear RGB in Blender) | 0.60, 0.52, 0.40 |

They were measured in the Compatibility renderer. Measure again in the Mobile renderer, which the phone uses.

### 4.5 Android export is simpler than the older documents say

With Godot's prebuilt template (`use_gradle_build=false`), a debug APK needs only: a JDK, Android `platform-tools`, Android
`build-tools`, and the 4.7.2 export templates. No NDK, no CMake, no Gradle, no Android Studio. The exported test APK was
28 MB, for Android 7 and newer, targeting API 36. (Signing was replaced by a stub in that test, so check the real signature.)

### 4.6 Traps

- gdUnit4 can exit with 0 and say "No test cases found" when a test file has a parse error. Judge by the number of tests. The gate does.
- `tests/test_smoke.gd` contains two tests that freeze the old plan: one demands that later `Config` sections stay empty, one
  demands exactly 13 signals. Update them as features land.
- The project has a virtual joystick node, `VirtualJoystick`, built into Godot 4.7.
- Models exported from Blender facing -Y face +Z in Godot. `player.gd` already turns characters that way.
- Screen up is world -Z. The camera sits on the +Z side and never rotates.

---

## 5. Toolchain (phase 0)

Check `uname -s` first. The list below is for the Mac. `tools/setup.sh` must support both systems, and must rebuild everything
in a fresh cloud machine with one command, because `.toolchain/` is not in git.

**Linux (cloud) differences.** The facts in section 4 were measured on Linux, so this route is proven except for real APK signing.

- Godot: `Godot_v4.7.2-stable_linux.x86_64.zip` from the same GitHub release, linked as `godot` on the `PATH`.
- Export templates go to `~/.local/share/godot/export_templates/4.7.2.stable/`. Editor settings are in `~/.config/godot/editor_settings-4.7.tres`.
- The JDK and Android command line tools: the Linux packages. An installed JDK 17 or 21 is fine.
- `bpy==5.3.1` has a Linux x86-64 build for Python 3.13.
- Windows for screenshots: `xvfb-run -a -s "-screen 0 1280x2600x24" godot ...`. With `--rendering-method gl_compatibility --rendering-driver opengl3`
  this worked without a graphics card. For the Mobile renderer, try software Vulkan (`mesa-vulkan-drivers`). If it fails, use Compatibility and log it.
- There is no phone and usually no emulator. Record 18.1 and 18.2 as unchecked and go on.
- If `dl.google.com` is blocked, write that at the top of `BLOCKERS.md`, build the web version (18.3) in every phase instead, and keep `tools/build_apk.sh` ready.

Write `tools/setup.sh`: safe to run again, installs only what is missing, prints versions at the end. Everything goes to
`.toolchain/`, which holds an empty `.gdignore` file and is listed in `.gitignore`.

1. **Godot.** `godot --version` should print `4.7.2.stable`. It is at `/Applications/Godot.app`, linked from `/usr/local/bin/godot`.
   If it is missing, download 4.7.2 for macOS from the official `godotengine/godot` GitHub releases into `.toolchain/` and export `GODOT`.
2. **Export templates.** `Godot_v4.7.2-stable_export_templates.tpz` from the same release (1.3 GB). It is a zip. Unpack the
   contents of `templates/` to `~/Library/Application Support/Godot/export_templates/4.7.2.stable/`. Needed now: `android_debug.apk`,
   `android_release.apk`, `version.txt`, and the web templates for 18.3.
3. **JDK 17**, Temurin, macOS aarch64, as a tar archive into `.toolchain/jdk`.
4. **Android SDK.** The "command line tools only" package for macOS from developer.android.com into `.toolchain/android-sdk/cmdline-tools/latest`.
   With `JAVA_HOME` set, run `sdkmanager --licenses` answering yes, then install `platform-tools` and `build-tools;36.0.0`.
5. **Godot editor settings.** In `~/Library/Application Support/Godot/editor_settings-4.7.tres`, set `export/android/java_sdk_path`
   (the JDK's `Contents/Home`) and `export/android/android_sdk_path`. Back the file up first. Change only those two lines. Godot
   creates its own debug keystore on the first export.
6. **Python 3.13 with Blender.** Install `uv` into `.toolchain/bin` (`UV_INSTALL_DIR`, `UV_NO_MODIFY_PATH=1`), create
   `.toolchain/venv` with Python 3.13, install `bpy==5.3.1`, `numpy`, `pillow`. Fallback: Blender for macOS copied into `.toolchain/`,
   used with `--background --python`.
7. **Export presets.** Commit `export_presets.cfg` with one preset named `Android`: `gradle_build/use_gradle_build=false`, only
   `arm64-v8a`, package `com.yakhnii.bearcamp`, name `Bear Camp`, signed, immersive mode on, permission `VIBRATE`, and
   `exclude_filter="tests/*, tools/*, docs/*, reports/*, prompts/*, addons/gdUnit4/*, *.md"`. No passwords in the file.

**Proof for phase 0:** the current grey-capsule game exports to `dist/bear-camp.apk`, `apksigner verify` accepts it, a phone is
installed to if one is connected, and `make_bear.py` produces a bear that Godot imports.

If a download source is blocked, use another official source. Never use unofficial mirrors for tools.

---

## 6. Game design

### 6.1 Five rules that decide every argument

1. **Movement is the only verb.** One thumb. Attacking, collecting, dropping, buying and hiring happen by being near.
2. **State lives in the world, not in menus.** The tower on your back is the inventory. The queue is the demand. The rack is the stock.
3. **Something visible changes at least every 90 seconds.**
4. **Every fix creates the next problem.** More meat overloads the fire. More fires outrun the customers. More customers need more meat.
5. **The player is never punished.** No health, no death, no lost progress, no waiting screens.

### 6.2 The loop

Walk to bears, automatic swings, meat bursts out, meat flies to your back, walk home, meat pours into the fire, cooked
meat fills the rack, customers take it and leave cash, walk over the cash, stand on a pad, something new appears.

One trip takes **15 to 30 seconds** for the whole game. Upgrades make each trip bigger, not longer. (Older documents say 25 to 40.
The economy model in section 8 shows 20 to 28.)

### 6.3 The first minute, exactly

| Time | What happens |
|---|---|
| 0 s | The game opens straight into the world. No menu, no logo, no text box. The hunter stands at the open north gate. Three bears are in view. A green arrow on the ground points at the nearest one. The joystick shows a small pulsing hand until first touch. |
| 5 s | First swings. Three hits, a satisfying burst, two pieces of meat. |
| 12 s | The stack reaches 5 and a "FULL" tag bobs over the player. The green arrow turns to the fire. |
| 20 s | Meat pours into the fire. The first customer is already waiting at the counter with a meat icon over the head. |
| 28 s | The first cash lands. The arrow points at it. |
| 35 s | The first pad glows. The arrow points at it. The player buys "bigger backpack". The pack visibly grows. |

After the first three purchases the guide arrow appears only when the player has done nothing useful for 8 seconds.

### 6.4 Bears

| Kind | Field | Health | Meat | Look |
|---|---|---|---|---|
| Polar bear | A, close | 3 | 2 | Cream fur, calm |
| Scarred bear | B, after fence 1 | 8 | 5 | 1.3x, greyer, a scar over the eye |
| Giant bear | C, after fence 2 | 60 | 40 | 3x, ice crystals on its back, one at a time |

- They wander slowly inside their field, look at the player when near, and never hurt anyone.
- Each hit: flinch, white flash, small push away, tiny snow burst. Death: the `death` clip, a pop, meat flies out in an arc,
  the body sinks into the snow within 0.8 s. No blood. It stays a cartoon.
- They return after 6 to 8 s: a puff of snow, then the bear climbs out of it. The giant returns after 25 s. A field never holds fewer than
  two living bears for longer than 3 s (except the giant's).
- **Special bears** roll on spawn. *Prime*, 6%, a faint blue shimmer, 3x meat. *Golden*, 0.5%, gold with sparkles, 10x meat and its own
  sound. After 150 bears without a golden one, the next is golden.
- **The giant** is an event. Every third time it is hit it rears up for 0.8 s with a red circle on the ground, then stamps. Being inside
  pushes the player back and drops 20% of the stack, which can be picked up again. Nothing else in the game pushes back.

### 6.5 Meat and the stack

- Meat bounces once, settles, and flies to the player when within 1.6 m, if there is room. Pieces left behind stay for 60 s, then fade.
- The stack is the star of the game. One column, a slight random turn per piece, and it **sways**: the higher the piece, the more it lags
  behind movement, like a spring. It leans back when you run and wobbles when you stop.
- Up to 20 pieces are drawn one to one. Above that each drawn piece stands for more, so 50 looks absurdly tall but stays on screen and cheap.
- When full, meat stays on the ground and a "FULL" tag bobs over the player, with a soft sound at most every 3 s.

### 6.6 Camp, cooking and customers

- **Drop zone** in front of the fires. Standing in it pours the stack out, one piece at a time, speeding up from 0.08 s to 0.02 s per piece. Pieces arc into
  the fire with the shortest queue. The rising pitch of the ticks is half the pleasure.
- **Fires** cook one piece at a time. Raw meat waits visibly on the fire's rack. Smoke and flame grow with the queue. Cooked meat hops to the shared **cooked rack**.
  Raw queue limit: 40 per fire. When all are full, the rest stays on the player's back.
- **Counters** each serve one customer at a time in 1.6 s. Customers walk in along a snowy path, queue (up to 5 per counter), show a meat icon
  with a number (1 to 3), take it, leave cash, and walk off happily with the meat. If there is no meat they wait and stamp their feet. They never leave angry.
- **Cash** lands in neat green stacks beside the counter and grows into a pile. Walking within 1.5 m makes the bills stream to the player with a rising
  sound, and the counter at the top ticks up. The pile is saved and has no limit.

### 6.7 Buy pads and upgrades

- A pad is a dashed white outline on the ground with an icon, a price and a filling colour. Stand still on it for 0.25 s and cash streams from the player into it. Any
  pad fills in at most 1.5 s if you can pay. If you run out, the progress stays, also after closing the game. Walking across a pad never charges.
- At most **three pads are visible**: the next three unbought in the order of table 8.2, minus those whose requirement is missing. The world never becomes a price list.
- Upgrades belong to real objects that change: the **backpack rack**, the **forge**, the **boot rack**, the **price board**. Each level alters the object and the hunter
  (bigger pack, better spear, new boots).
- On purchase: a short slow-down, the object pops in with an overshoot, snow puff, sound, vibration, and the camera glides to it for 1 s when it is off screen. The
  player keeps control. Then the next pad appears.

### 6.8 Expansion

- **Fence 1** pushes the camp east and south and opens the way to field B. **Fence 2** does it again and opens field C.
- The old fence sinks into the snow, the new one rises post by post, and the ground changes from snow to trodden earth in a wave.
- Every expansion brings lamps, crates and tents. By the lodge the camp should look three times richer than at the start.

### 6.9 Workers

Automate the chore before the fun, and never let it beat the player.

- **Hauler**: picks up loose meat from the ground in any open field, carries up to 6 with the same swaying stack, brings it to the fires. Works alone too, collecting what the
  player leaves behind.
- **Hunter**: hunts in field A, or B once open, at 40% of the player's swing rate with the player's spear level. Leaves the meat for haulers. Never touches the giant.
- **Cashier**: stands at the counters and brings all cash to one pile next to the pads.
- Each is hired at a hut. They wear blue like the player, with a different hat for each job. When idle they warm their hands at the fire.
- Workers walk in straight lines between waypoints (gate, field, drop zone). No pathfinding. They must never get stuck on fences, on each other or on the player.

### 6.10 The end, and after it

- The **Hunting Lodge** is the last pad. It rises in stages with the camera circling once, fireworks, and a panel with the player's totals.
- Then a sled appears at the south gate with the pad **"New valley"**. It shows what stays (50% more money from every sale, permanently, for each move) and what starts over
  (everything else). It needs two seconds of standing and a confirmation.
- A new valley has a different time of day and tint: dawn, dusk, night with aurora, storm, then around again. Prices grow by 1.35x per move.

### 6.11 Coming back

- With at least one hunter and one hauler, the camp earns while the game is closed: 50% of the workers' own production, up to 2 hours.
- On return: a panel, "Your camp earned $1,240", with one large button, "Collect". Only if at least 60 s passed and the amount is at least $10.
- A clock that was set backwards gives nothing and breaks nothing.

---

## 7. The map

One unit is one metre. North is -Z, which is up on the screen. Coordinates are (x, z) on the ground, and starting values: keep the order and spacing,
adjust freely after looking at screenshots. A test must prove that no two interaction zones of the same stage are closer than 2.4 m, and that nothing solid
stands on the path between the gate, the drop zone and the counters. It must also prove that every pad lies inside the camp stage in which it first appears.

| Thing | Position |
|---|---|
| Camp, stage 1 | x -6 to 6, z -5 to 6 |
| Camp, stage 2 (fence 1) | x -6 to 11, z -5 to 10 |
| Camp, stage 3 (fence 2) | x -6 to 15, z -5 to 14 |
| North gate, always open, 4 m wide | (0, -5) |
| Player start | (0, -3), facing north |
| Fires 1, 2, 3 | (-2, -2.2), (2, -2.2), (6.8, -2.2) (fire 3 needs stage 2) |
| Drop zone, radius 1.5 | (0, 0) |
| Cooked rack | (-4.6, 1.2) |
| Counters 1, 2, 3, on the west fence | (-6, 2.4), (-6, 5), (-6, -0.4) |
| Customer queues | From each counter westward, 1.1 m apart; arrive from (-20, 8), leave to (-20, -4) |
| Cash piles | (-4.4, 3.2) and so on, 1.6 m inside each counter |
| Backpack rack, forge, boot rack, price board | (4.6, 3.6), (4.6, 0.8), (1.8, 4.9), (-2, 4.9) |
| Fence pads 1 and 2 | (4.4, -2.6), then (6.4, 7.6) |
| Hauler huts, hunter huts, cashier hut | (9.4, 1), (9.4, 4.6), (-3.2, 7.6) |
| Hunting Lodge | (11, 11) |
| Sled | (4, 13) |
| Field A | x -8 to 8, z -8 to -17 |
| Field B | x -9 to 9, z -19 to -28 |
| Field C, a round arena | Centre (0, -36), radius 7 |

- A low rock ridge with a 5 m gap separates the fields. Before a fence is bought, the gap holds a gate of ice that shatters on purchase. Show the bears behind it, so the player
  sees what comes next.
- Forest, rocks and hills close the world. The player can never fall, leave or see the edge of the ground.
- Trees must not hide the player: none between the camera and the play area south of the camp.
- The camera stays as built (behind and above, never rotating), with FOV 55 as a new `Config.CAMERA` key, which shows about 11.5 m of width at the player. It glides out by up to 15% as the
  stack grows, and to 1.3x in the giant's arena.

---

## 8. Numbers

`tools/econ_sim.py` is a model of the whole economy. It produced these numbers. Copy them into `src/autoload/Config.gd`, keep both files equal with a test, and change them only when the model
and the bot agree that it helps.

### 8.1 Levels

| Upgrade | Level 0, 1, 2, ... |
|---|---|
| Backpack capacity | 5, 8, 12, 18, 26, 36, 50 |
| Spear damage | 1, 2, 3, 5, 8 |
| Walking speed, m/s | 4.5, 5.2, 5.9, 6.6 |
| Price per piece, $ | 5, 8, 12, 18, 27, 40 |
| Cooking time per piece, s | 1.2, 0.8, 0.5 |

### 8.2 Pads, in order

| # | id | Cost | Needs | | # | id | Cost | Needs |
|---|---|---|---|---|---|---|---|---|
| 1 | cap_1 | 19 | | | 18 | hunter_2 | 2,300 | hunter_1 |
| 2 | spear_1 | 46 | | | 19 | hauler_2 | 2,300 | hauler_1 |
| 3 | cap_2 | 68 | cap_1 | | 20 | price_3 | 3,500 | price_2 |
| 4 | speed_1 | 98 | | | 21 | fire_3 | 5,300 | fence_1 |
| 5 | fire_2 | 130 | | | 22 | spear_3 | 5,700 | spear_2 |
| 6 | price_1 | 150 | | | 23 | cap_5 | 5,800 | cap_4 |
| 7 | fence_1 | 300 | | | 24 | fence_2 | 6,800 | fence_1 |
| 8 | cap_3 | 300 | cap_2 | | 25 | counter_3 | 6,300 | counter_2 |
| 9 | hauler_1 | 430 | fence_1 | | 26 | cook_2 | 7,700 | cook_1 |
| 10 | hunter_1 | 460 | hauler_1 | | 27 | price_4 | 8,200 | price_3 |
| 11 | spear_2 | 800 | spear_1 | | 28 | speed_3 | 12,000 | speed_2 |
| 12 | counter_2 | 850 | | | 29 | hunter_3 | 15,000 | hunter_2, fence_2 |
| 13 | price_2 | 950 | price_1 | | 30 | hauler_3 | 15,000 | hauler_2, fence_2 |
| 14 | cook_1 | 1,400 | | | 31 | cap_6 | 19,000 | cap_5 |
| 15 | cap_4 | 1,500 | cap_3 | | 32 | spear_4 | 20,000 | spear_3 |
| 16 | speed_2 | 1,800 | speed_1 | | 33 | price_5 | 22,000 | price_4 |
| 17 | cashier | 2,000 | counter_2, fence_1 | | 34 | lodge | 45,000 | fence_2 and all of 1 to 33 |

In the model the first pad is bought after 15 s, hiring starts after about 7 minutes, and the lodge is reached after 65 minutes. The longest wait is 5 minutes, just before the lodge.

### 8.3 Everything else

| Area | Values |
|---|---|
| Combat | swing every 0.5 s; damage lands 0.18 s into the swing; starts within 2.4 m; hits everything within 2.2 m in a 200° front arc; the player can move while swinging |
| Fields | A and B hold 6 bears, C holds 1; wander speed 0.8 m/s; respawn 6 to 8 s, giant 25 s |
| Meat | pop 2.5 to 4 m/s up, 1 to 2 m/s sideways; can be collected after 0.35 s; magnet 1.6 m; flight 0.22 s; lifetime 60 s; at most 120 loose pieces, then the oldest merge |
| Customers | one per open counter every 1.6 s while its queue has room; order 1 to 3 pieces, 2 on average; served in 1.6 s; walking speed 2.2 m/s |
| Workers | walk at 3 m/s, 25% faster per boots level; hauler carries 6; hunter swings every 1.25 s |
| Pads | dwell 0.25 s while slower than 0.4 m/s; fills in 1.2 s, at most 1.5 s |
| New valley | income x1.5 for each move, prices x1.35 for each move |

---

## 9. Code

### 9.1 Structure

Godot 4.7.2, GDScript with static types everywhere, Mobile renderer, portrait 1080 x 1920, 60 fps, 60 physics steps. No other languages, frameworks or add-ons in the game.
gdUnit4 is for tests only.

```
src/autoload/   Config, Events, GameState, SaveManager, Audio
src/systems/    bear.gd, bear_field.gd, player_combat.gd, meat_pool.gd, carry.gd, cooking.gd, counter.gd,
                customer.gd, cash_pile.gd, buy_pad.gd, pad_director.gd, camp.gd, worker.gd, giant.gd, guide.gd, valley.gd
src/ui/         camera_rig.gd, stack_visual.gd, hud.gd, floating_text.gd, feedback.gd, panels/
scenes/         written by tools/build/ only
tools/          build/ blender/ audio/ bot/ setup.sh econ_sim.py gate.py grok-loop.sh
tests/          one file per system
```

A scene file sits next to nothing by hand: the builder names it, the script it uses lives in `src/`. `scenes/player/player.gd` may stay where it is.

### 9.2 Rules

1. Every number a designer might change is in `Config.gd`. No bare numbers in systems.
2. Systems talk through `Events`. A system may hold a reference to its own children only. References to shared places (drop zone, gate, rack) are set by the scene builder.
3. Only `GameState` changes saved data. It validates, changes, then emits.
4. Everything that appears during play comes from a pool: bears, meat, bills, customers, labels, particles. No `instantiate()` after loading, no `queue_free()` in the loop.
5. No allocations or string building in `_process` and `_physics_process`. Update labels only when the value changes.
6. Bears, customers and workers are moved by simple code, not by physics bodies. Only the player is a `CharacterBody3D`. Find neighbours with distance checks against arrays, not with physics queries.
7. Time-based logic uses `delta` and takes a seedable `RandomNumberGenerator`, so that tests and the bot repeat exactly.
8. Functions stay short, files under about 300 lines. Comments explain why, not what. No unused code.
9. Replace the `ui_*` movement actions with `move_left`, `move_right`, `move_up`, `move_down` (dead zone 0), bound to the arrow keys, WASD and the joystick. Otherwise buttons will steal the joystick's input.

### 9.3 Events to add

The 13 existing signals stay where they fit. Extend `Events.gd`, its documentation and its test together. Expect at least: `swing_started`, `bear_spawned(kind, pos)`, `special_bear_died(kind, pos)`,
`stack_changed(count, capacity)`, `stack_full`, `raw_changed(fire, count)`, `cash_dropped(amount, pos)`, `cash_collected(amount)`, `pad_progress(id, paid, cost)`, `pad_revealed(id)`, `camp_expanded(stage)`,
`giant_warning(pos)`, `player_knocked`, `lodge_built`, `valley_changed(index)`, `offline_ready(amount, seconds)`, `setting_changed(key, value)`.

### 9.4 Behaviour that tests must cover

| System | Prove at least |
|---|---|
| Combat | three hits kill a polar bear at level 0; the arc and radius include and exclude correctly; two bears in reach are both hit; no swing without a target; swing rate does not depend on frame rate |
| Bear field | the count never exceeds the limit; bears stay inside; respawn timing; the special-bear guarantee; 200 deaths create no new nodes |
| Meat and carry | capacity is respected; nothing is lost or doubled between ground, back, fire, rack and customer over 1,000 random operations |
| Cooking | time per level; the shortest queue is chosen; the limit holds; saving in the middle loses at most the piece being cooked |
| Customers | they queue in order; none is skipped; no payment without meat; payment equals pieces x price x valley bonus, rounded once |
| Pads | walking across charges nothing; partial payment survives saving; exact balance works; no negative money; requirements and the limit of three; every id in 8.2 exists once in the world |
| Workers | hauler alone collects leftovers; no two haulers chase the same piece; ten simulated minutes without anyone stuck |
| Save | every field survives; versions 0 and 1 migrate; a corrupt file falls back to the backup; no crash on an empty file |
| Offline | exact amount for a fixed time; the 2-hour cap; clock set backwards; no workers means nothing |
| New valley | the right things reset, the right things stay |

---

## 10. Saving

`user://save.json`, schema version 2. Write to a temporary file, then rename. Keep the previous file as `save.bak`.

```json
{
  "version": 2, "money": 0, "pending_cash": 0,
  "owned_pads": [], "pad_paid": {"cap_1": 7},
  "raw_stock": 0, "cooked_stock": 0, "carried": 0,
  "valley": 0, "bears_since_golden": 0, "last_seen_unix": 0, "tutorial_step": 0,
  "settings": {"sound": true, "music": true, "vibration": true},
  "stats": {"bears_killed": 0, "golden_killed": 0, "meat_sold": 0, "money_earned": 0, "playtime_sec": 0, "tallest_stack": 0}
}
```

- Capacity, speed, damage, price, fires, counters and workers are **calculated from `owned_pads`**, never saved. One source of truth. This replaces the older fields in `GameState`, whose tests must follow.
- Save every 10 s, after every purchase, and when the app is paused, loses focus or closes. Android may kill the app without warning.
- Loading rebuilds the camp from `owned_pads` at once, without animations.
- `SaveManager` must accept another file path, so that tests and the bot never touch the real save.

---

## 11. Interface

Little, large, readable at arm's length. Everything sits inside the safe area and works from 16:9 to 21:9.

- **Top left:** money with a cash icon, short form above 9,999 (12.4K, 3.1M). It bounces when it rises.
- **Top right:** a small gear. It opens a panel with sound, music, vibration, "Start over" (asks twice) and the credits. The game pauses behind it.
- **Joystick:** appears where the thumb lands, anywhere in the lower 60% of the screen. Base 260 px, knob 120 px, white at 35% opacity. Full speed at 70% of the throw.
- **In the world:** the capacity tag over the player (`12/18`, "FULL"), floating `+$24`, pad prices, queue bubbles, the green guide arrow, and an arrow at the screen's edge for off-screen targets.
- **Panels:** offline earnings, lodge finished, new valley. One idea and one large button each. They open with a bounce in 0.2 s.
- One rounded, bold, openly licensed font (OFL) with a dark outline, at least 44 px in the 1080-wide layout. If none can be downloaded, use Godot's default font with an outline.
- Use icons before words. All words are English and live in one file, `src/ui/strings.gd`.
- Buttons are at least 130 px high. The Android back button closes the open panel, and otherwise shows "Leave the game?". It never quits at once.

---

## 12. Art

### 12.1 Look

Chunky, faceted, low-poly shapes with flat colours, as in the bear from `make_bear.py`. Large heads, thick limbs, no thin details. Warm light and warm colours inside the fence, cold blue outside.
The player must be the first thing the eye finds in every screenshot.

| Use | Colour | Use | Colour |
|---|---|---|---|
| Snow | `#b9cfe0` | Raw meat, fat | `#d8434e`, `#f6d9d2` |
| Trodden earth | `#9a7a5c` | Cooked meat | `#8f4a26` |
| Wood, snow caps | `#8a5a34`, `#e3edf4` | Cash | `#3fae5a` |
| Player and workers | `#2f7fd1` | Fire | `#ff9a3c` |
| Customers | `#e0803a`, `#3f9f8c`, `#8a62b8`, `#c94f6d` | Pad, guide arrow | `#ffffff`, `#5fd35f` |
| Pine | `#3f6f63` | Sky | `#a9c8e0` |

These are starting colours on screen. Check them in screenshots, because light changes them.

### 12.2 Models

Each has a generator in `tools/blender/` and a `.glb` in `assets/models/`. One shared helper file for blobs, boxes, bones and clips.

| Model | Triangles, at most | Clips or notes |
|---|---|---|
| Bear | 1,500 | exists; add `attack` for the giant, material variants for scarred, prime, golden |
| Hunter (also workers) | 1,500 | `idle`, `run`, `swing`, `carry_idle`, `carry_run`, `hire_wave`; parka with fur hood; swappable hat, pack (7 sizes) and spear (5 levels) |
| Customer | 1,200 | `idle`, `walk`, `wait_cold`, `walk_carry`; four colours, two body shapes |
| Meat, raw and cooked | 80 | thick steak with a pale rim; readable from 11 m away |
| Fire, cooked rack, counter, cash bundle | 600 each | the fire has logs, stones and a pan |
| Backpack rack, forge, boot rack, price board | 600 each | visible change per level |
| Fence post and rail, gate, ice gate | 120 each | sharpened logs with snow on top |
| Huts, tent, lamp, crates, sled | 800 each | |
| Hunting Lodge | 4,000 | four building stages |
| Pines (3), rocks (3), hills, ridge | 300 each | drawn with `MultiMeshInstance3D` |

- The swing must read clearly: a windup, a fast strike, a follow-through. It is seen ten thousand times. Spend the most time here and on the bear's hit and death.
- Characters are vertex-coloured or share one small palette texture. Few materials means few draw calls.
- Judge every model from the game camera, not from a close-up. Save a contact sheet of each model from four sides, plus one from the game camera, to `reports/shots/models/`.
- **App icon:** render a bear's face with a towering stack of meat behind it on ice blue, as adaptive icon layers. Splash screen: the same bear on plain ice blue.

---

## 13. Sound

Write `tools/audio/make_sfx.py` (numpy) to synthesise all effects as `.wav`, plus a calm 60-second music loop with soft plucks and bells. CC0 packs may replace them only if their pages allow downloading and the licence is recorded.

Needed: swing (3 variants), hit (4), bear pop (3), golden bear, meat pickup, stack full, deposit tick, sizzle loop, cash land, cash stream, pad fill, purchase, build, expansion, hire, customer happy, giant warning,
giant stamp, button, panel, lodge fanfare, wind loop.

- Random pitch of about 6% on everything that repeats. Pickup, deposit and cash sounds rise in pitch within a streak and reset after 0.6 s.
- At most 12 voices. The same sound at most every 40 ms. Peaks under -3 dB, no clicks at start or end: check this in code, since you cannot hear it.
- Sound stops when the app is paused, and follows the settings.

---

## 14. Feel

This is what separates a good game from a working one. All of it is presentation: driven by `Events`, never changing results.

| Moment | Feedback |
|---|---|
| Hit | 0.03 s freeze on the bear only, white flash, squash to 0.85 and back, snow burst, 0.05 m camera nudge |
| Bear dies | 0.06 s freeze, pop, meat fountain, vibration 20 ms |
| Golden bear | time at 0.4x for 0.4 s, gold sparkles, "GOLDEN!" |
| Pickup | piece arcs up and lands on the stack, the stack squashes slightly |
| Deposit | pieces arc in quick rhythm, the fire flares |
| Cash | bills stream in a curve, the money counter pulses |
| Purchase | overshoot pop, ring of snow, vibration 35 ms |
| Running | small snow puffs, footprints that fade (one `MultiMesh`) |

- Vibration at most every 80 ms, and never when switched off.
- Never freeze or slow the whole game more often than once in 2 s.
- Particles: at most 6 systems at once, small and mostly opaque. No full-screen transparency.
- Falling snow: light, near the camera, under 120 flakes.

---

## 15. Performance

Target: 60 fps on a mid-range Android phone from about 2021, warm but not hot after 20 minutes.

| Budget, full camp with everything moving | Limit |
|---|---|
| Draw calls | 150 |
| Triangles on screen | 120,000 |
| Lights with shadows | 1, the sun |
| Other lights | 3, without shadows |
| Nodes after 30 minutes compared with minute 5 | no growth |
| Script time per frame on the Mac | 2 ms |
| APK | 120 MB, aim for 60 |

Use texture compression ETC2, `MultiMesh` for repeated things, a small shadow distance (about 35 m), and staggered thinking for NPCs (a quarter of them each physics frame, with interpolated movement).
Render 3D at 85% scale if the fill rate is the limit. The current `soft_shadow_filter_quality=0` is right. The Mac cannot prove phone performance, so state that in `REPORT.md`, and use an emulator or phone when
there is one.

---

## 16. Checking quality

### 16.1 Four layers

1. **Tests** (`tests/`): fast, headless, for every rule in 9.4. Every bug that is found gets a test first, then the fix.
2. **The bot** (`tools/bot/`): plays the real game through real input. It never calls game functions to make progress; it only presses movement actions and reads state to decide where to walk.
3. **Eyes**: screenshots and short frame sequences from a real window, looked at by you.
4. **Critics**: fresh subagents that did not build the thing.

### 16.2 The bot

`tools/bot/run_bot.gd`, run with `--headless --fixed-fps 60`. Arguments after `--`: `mode`, `seed`, `minutes`, `out`, and optionally `human=1`, which adds 0.25 s reaction time, 15° wobble and short pauses.

| Mode | Purpose |
|---|---|
| `smoke` | 3 minutes. After every gameplay feature |
| `full` | From nothing to the lodge, `human=1`. Seeds 1, 2 and 3 for the final gate, files `reports/bot/full_1.json` and so on |
| `soak` | 30 minutes in the finished camp. Watches nodes, memory and stuck workers |
| `chaos` | Random movement, random app pauses, saving and loading at random moments. Afterwards all meat and money must add up |
| `idle` | Does nothing for 5 minutes. Nothing may break |

Each run writes JSON with at least these keys, which the gate reads:

```json
{"first_kill_s": 5.1, "first_purchase_s": 34, "trip_median_s": 23, "longest_purchase_gap_s": 290,
 "all_pads_minutes": 68, "stuck_events": 0, "script_errors": 0}
```

`stuck_events` counts 10 s without progress toward a chosen target, for the bot or any worker. `script_errors` counts error lines in the run's own output. Also record a timeline of purchases, income per minute, the
bottleneck each minute, node count, and the slowest frame.

Compare the timeline with `econ_sim.py`. If they differ by more than 30%, find out why before changing prices.

### 16.3 Eyes

`tools/shots/take_shots.gd` runs in a window (not headless: a headless run cannot draw) with the Mobile renderer at 1080 x 2400 and 1080 x 1920. It builds staged moments and saves `reports/shots/*.png`: first second, mid-swing,
bear burst, stack of 5, 18 and 50, deposit, busy counters, cash pile, buying a pad, each camp stage, giant, golden bear, night valley, every panel.
`tools/shots/stats.py` writes `reports/shots/stats.json` with, for each picture, `clipped` (share of pixels where every channel is at least 250), `dark` (share where every channel is at most 12) and `colors` (distinct
colours after reducing each channel to 4 bits).

Then **open the pictures and look**, and answer in writing: What does the eye see first? Can a stranger tell what to do? Is the player clear of the background? Is any text cut or tiny? Does anything float, clip or
flicker? Would this picture make someone tap an ad? For motion, save 12 frames over 1 s into one contact sheet, and check the swing, the walk cycle, the stack sway and the bear's death.

If you cannot view images in this session, say so in `DECISIONS.md`, rely on the statistics and on projected positions, and mark the visual review as unverified in `REPORT.md`. Never pretend.

### 16.4 Critics

At the end of every phase, start a `critic` with only this file, the screenshots, the bot reports and the code. Ask for the ten worst problems with evidence, not for praise. Fix what is serious, log what you decline and why.
For the final gate, four separate critics write `reports/reviews/design.md`, `visual.md`, `performance.md` and `code.md`. Each ends with one line, `VERDICT: PASS` or `VERDICT: FAIL`. After a FAIL: fix, then a **new** critic.

---

## 17. Phases and features

`PROGRESS.md` holds the same list as checkboxes. Work from top to bottom. You may split a feature into `F3.2a`-style steps in your notes, but the box and the commit ID stay `F3.2`. New features you add get the next free number in the phase.

**End of a phase:** all boxes ticked, `gate.py phase` green (from phase 2 on), a critic's review handled, an APK built, a tag set.

| Phase | Result you can play |
|---|---|
| 0 Foundation | The existing capsule game as an APK, built with one command. Model and scene pipelines work |
| 1 World and hero | A real hunter runs through a snowy camp with fence, forest and good light |
| 2 Bears | Hitting bears feels good. The bot can hunt |
| 3 Meat | Burst, pickup, swaying tower, pouring into the fire |
| 4 Money | Cooking, customers, cash. The loop pays |
| 5 Growth | All pads, upgrades, both expansions, field B |
| 6 Memory | Saving, offline earnings, settings |
| 7 Workers | The camp runs without you |
| 8 Finale | Giant bear, special bears, lodge, new valley |
| 9 Polish | Sound, effects, guide, icon, balance |
| 10 Release | Performance, soak, all reviews, final APK, report |

**Kill point after phase 3.** Before building the economy, look hard at 60 seconds of play: the contact sheets, the bot's rhythm, a critic's opinion. If hunting and carrying are dull, improve phases 2 and 3 now. Nothing later repairs a dull core.

---

## 18. Getting it onto the phone

### 18.1 Android, the main result

`tools/build_apk.sh` runs the import, then exports `dist/bear-camp.apk` with the `Android` preset, then verifies the signature. If `adb devices` shows an authorised phone: `adb install -r`, start it, wait 20 s, take a screenshot with
`adb exec-out screencap -p`, and read `adb logcat` for errors. Then run a 3-minute session driven by `adb shell input swipe`. Never uninstall another app or change phone settings.

**Handing it over from the cloud.** `dist/` is not in git, so the owner would never get the file. After phases 3, 5, 8 and 10, copy the APK to
`release/bear-camp.apk` and commit it as `chore(release): playable build after phase N`. It must be under 95 MB, because GitHub refuses larger files.
`release/` gets a `.gdignore` file, so the game never packs its own APK.

### 18.2 Emulator, when there is no phone

If at least 15 GB are free, install the emulator and an `arm64-v8a` system image into `.toolchain/`, and do the same there. Try this for at most one hour in total. It proves that the app starts and reacts to touch, not that it is fast.

### 18.3 If the owner has an iPhone

The owner's reference screenshots look like they came from an iPhone, and an APK cannot run there. Installing a native iPhone app needs the owner's Apple ID, so an agent cannot do it alone. Therefore also produce a web version in phase 10:
preset `Web`, no threads, `dist/web/`, and `tools/serve_web.sh`, which serves it on the local network and prints the address to open in the phone's browser. It uses the Compatibility renderer, so take screenshots of it too. It may look slightly simpler. It must be playable by touch.
The Android version has priority wherever they conflict.

---

## 19. Final checklist

Go through it with evidence for each line in `reports/final_checklist.md`.

- [ ] A fresh install starts in under 5 s into the world, without a menu.
- [ ] The first minute matches 6.3. The bot confirms the times.
- [ ] Three full bot runs reach the lodge in 45 to 100 minutes.
- [ ] Pads: every one bought at least once, and every effect visible.
- [ ] Killing the app at 20 random moments never loses more than 10 s.
- [ ] Offline earnings, the new valley, and "Start over" work after an app restart.
- [ ] The tallest stack stays on screen on 16:9 and 21:9.
- [ ] No placeholder is left: no capsule, no grey box, no default icon, no "TODO", no debug text.
- [ ] Nothing in the game carries another game's name or art. `assets/LICENSES.md` is complete.
- [ ] 30 minutes of soak: no node growth, no errors.
- [ ] All four critics passed. `gate.py final` is green.
- [ ] `REPORT.md` is written.

---

## 20. If there is time left

Only when everything above is finished and green. Take one at a time, as a normal feature with its own commit, and keep it only if a critic agrees it makes the game better.

1. Three visual hats for the hunter, found as rare drops from golden bears.
2. A fishing hole that gives a second food with its own rack, unlocked in valley 2.
3. A dog that follows the player and fetches loose meat.
4. A snowstorm event of 60 s in which bears come in double numbers.
5. Small goals ("carry 30 at once") that pay cash, one at a time, shown beside the money.
6. Ukrainian and German texts.

---

## 21. When something does not work

| Problem | Do this |
|---|---|
| The same fix failed twice | Stop. Write down what the evidence shows. Reproduce it in the smallest possible script. Then fix the cause |
| `bpy` does not install | Blender as an app in `.toolchain/`. Then: build characters from Godot primitives, one mesh per limb, animated by an `AnimationPlayer` on the limbs |
| Android download blocked | Other official channels. Then continue with the game and retry in each phase |
| APK export fails | Read the message: Godot names each missing part. Compare with 4.5. Delete `.godot/` and import again |
| Screenshots are black | The run was headless. Use a window |
| The bot passes, but a critic finds it dull | The critic is right. Work on sections 6.4, 6.5 and 14 before adding content |
| Bot and economy model disagree | Trust the bot. Measure trip time, kills per trip and queue lengths, find the one that differs |
| Out of time in a session | Commit what is finished, revert or stash what is not, write "Next step" |
| Only a person could do it | `BLOCKERS.md`, build the fallback, continue |

---

## 22. The report

`REPORT.md`, at most one page, in simple English for the owner:

1. What the game is now, in three sentences.
2. How to install it: the exact steps for Android, and for the browser version.
3. What to try first, and what is worth looking at.
4. What was checked, and how. What could **not** be checked.
5. Decisions he might want to change, with the place in `Config.gd`.
6. The three things you would improve next.
