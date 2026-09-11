# 06 — Agent workflow

## The honest framing

A swarm that builds the whole game in parallel does not work for this project. The codebase is
~20 GDScript files that all read `Config` and talk through `Events`; four agents building it at
once produce four incompatible halves and a merge nobody understands. Anthropic's own guidance
names coding as a poor fit for multi-agent; Claude Code's agent-teams docs warn that two agents
on one file overwrite each other. And no agent can tell whether killing a bear feels good on a
phone — that judgement is the critical path and it is serial.

What works: **one lead session per milestone, delegating narrow jobs to specialist subagents,
serially**, each with a clean context and a verifiable output. Parallel worktrees only where
file sets genuinely do not intersect (about three times in the whole project).

## Sessions

- Start each milestone in a **fresh** Claude Code session (VS Code → Pixel Agents panel → `+ Agent`).
- Type `/milestone M<n>`. The command reads `CLAUDE.md`, `PLAN.md`, `docs/03-milestones.md`,
  states the file list, delegates, tests, audits, and hands back editor + phone steps.
- Report bugs back with the exact symptom and the output-panel error. Fix prompts are written
  from that, not from a drifting session.
- When a milestone is accepted: update the status table in `PLAN.md` and the "Current milestone"
  line in `CLAUDE.md`, commit.

## Subagents (`.claude/agents/`)

| Agent | Owns | Writes? |
|---|---|---|
| `gd-system` | one gameplay system in `src/systems/` or one autoload, plus its gdUnit4 test | yes, one `.gd` per call |
| `gd-ui` | HUD, feedback, carry visual, floating text, camera — presentation only | yes, `src/ui/` |
| `loop-auditor` | the numbers in `Config.gd` vs the design targets | no — reports |
| `mobile-guard` | Android performance and export safety review | no — reports |

Split by **ownership**, never by feature. A "bear agent" and a "meat agent" would edit the same
three files — that is the split that creates conflicts.

## What parallelizes

| Milestone | Parallel? | Why |
|---|---|---|
| M0 | no | mostly human + Android SDK |
| M1–M3 | **no, deliberately** | the fun test; tuning by feel between runs |
| M4 | partly | `cooking.gd` and `customer_queue.gd` are separate; sequential is ~20 min slower with no merge |
| M5, M6 | no | scene placement / touches everything |
| M7 | partly | hauler then hunter, sequential is safer |
| M8 | **yes** | sound, particles, HUD polish, haptics — disjoint files; three worktrees |
| M9 | read-only parallel | several reviewers, nobody writes |
| M10 | **yes** | ads, analytics endpoint, store copy — unrelated |

Worktrees: `claude --worktree <name>` → `.claude/worktrees/<name>`, enforced isolation.
Each worktree has its own `.godot/` import cache — slow first run, keep `.godot/` gitignored.

## Observability

- **Pixel Agents** (VS Code panel) — the running office. Enable *Settings → Instant Detection
  (Hooks)* for accuracy and *Watch All Sessions* to include sessions started outside the panel.
- `claude agents` — CLI panel of background sessions with status.
- `ccusage` — what everything cost, from local transcripts. Install before running parallel sessions.
- OTel → Grafana (`CLAUDE_CODE_ENABLE_TELEMETRY=1`) if a dashboard is wanted; ~1 hour to set up.

No tool renders a live tree of nested subagents with per-node status. Do not go looking for one.

## Verification an agent can actually do

- gdUnit4 headless: unit and scene-runner tests with simulated input and orphan detection.
- `godot --headless --path . --import` for a clean import.
- A Godot MCP server (`Coding-Solo/godot-mcp` or an in-editor one) can run the project and read
  console errors. Optional; not needed for M0–M3. Third-party only — no official Godot MCP exists.

An agent cannot judge feel, framerate on a device, or visual correctness. It should say so.
