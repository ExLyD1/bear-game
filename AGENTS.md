# Bear Camp: rules for every agent

A complete 3D arcade-idle Android game in Godot 4.7.2 and GDScript, built without a human in the loop.

- **SPEC.md is the authority.** It wins over `CLAUDE.md`, `PLAN.md` and `docs/`. Read sections 1 to 5 before working, then the sections your task names.
- `PROGRESS.md` is the plan and the memory. `DECISIONS.md` holds choices. `BLOCKERS.md` holds obstacles.
- `.claude/` belongs to the old workflow. Ignore its agents and its `/milestone` command.
- Never ask the owner. Decide, log it, continue.

## Always

1. **One finished feature, one commit**, with its ID: `feat(meat): magnet pickup [F3.2]`. Do not wait for the end of a phase.
2. Before every commit: `python3 tools/gate.py fast` is green. Tick the box in the same commit.
3. Every number in `src/autoload/Config.gd`. Systems talk through `Events`. Only `GameState` changes saved data.
4. Scenes are made by scripts in `tools/build/`, and Godot writes the file. Never edit `.tscn`, `.tres`, `.uid` or `.import` by hand.
5. Static types. Pools instead of `instantiate()` during play. A test with every rule.
6. "Done" means you saw it work and can show the output.

## In a cloud session

Run `bash tools/setup.sh` first if it exists. Push to your working branch after every feature, because the machine is temporary. See SPEC.md 2.2, 5 and 18.1.

## Never

- Leave work for a human, or stop to ask.
- Change `tools/gate.py` to make something pass, or delete a test.
- Touch files outside this repository, except those listed in SPEC.md 2.3. No sign-ins, no purchases. On the owner's Mac also no `sudo` and no push.
- Use names, art or sounds from existing games.

## Commands

    python3 tools/gate.py fast | phase | final
    godot --headless --path . --import
    godot --headless --path . --fixed-fps 60 -s tools/bot/run_bot.gd -- mode=smoke seed=1
    bash tools/build_apk.sh
    python3 tools/econ_sim.py

Subagents: do only the task you were given, touch only the files it names, do not commit, and report the command you ran with its real output.
