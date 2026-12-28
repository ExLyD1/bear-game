Build the complete game described in SPEC.md, from start to finish, without asking me anything. Nobody is available to answer.

First read AGENTS.md, SPEC.md, PROGRESS.md, DECISIONS.md and BLOCKERS.md in this repository, then follow prompts/ITERATE.md.
You are the orchestrator: give work to subagents as SPEC.md section 3 describes, and check their work yourself.

This is a cloud Ubuntu machine. Follow the Linux and cloud notes in SPEC.md 2.2, 5 and 18.1. If a working branch from an earlier
session has newer work than main, continue from it.

Work through PROGRESS.md from top to bottom. After every finished feature: run `python3 tools/gate.py fast`, tick the box, commit with
the feature ID, and push to your working branch. Do not wait for the end of a phase, and do not stop after one phase.

Keep going until every feature is done and `python3 tools/gate.py final` passes. If you must stop earlier, push everything and write the
exact next step in PROGRESS.md.
