---
description: Run one Bear Camp milestone end to end (usage: /milestone M3)
---
Read CLAUDE.md, PLAN.md and docs/03-milestones.md before anything else. Confirm that
$ARGUMENTS matches the "Current milestone" line in CLAUDE.md; if it does not, stop and ask.

Milestone: $ARGUMENTS

Sequence:
1. Restate the milestone's Goal and Definition of Done in two lines. List every file this
   milestone will touch. If the list exceeds what docs/03-milestones.md scopes, stop and ask.
2. Read docs/02-architecture.md. Read the files you will change.
3. Delegate each system/autoload to `gd-system`, ONE AT A TIME, each with its gdUnit4 test.
   Wait for each report before the next.
4. Delegate presentation work to `gd-ui`, after the systems it depends on exist.
5. Collect every .tscn / editor request from the subagents into ONE numbered "In the Godot
   editor" list for the human. Never edit scene files yourself.
6. Run `loop-auditor` if any Config number changed.
7. Run `mobile-guard` on every changed file. Fix findings that are in scope; list the rest.
8. Run the full test suite headless and paste the output.
9. Re-read every file you changed, start to finish. List anything added that the milestone did
   not ask for, and remove it.
10. Hand back: (a) "In the Godot editor" steps, (b) "On the phone" test steps mapped to the
    Definition of Done, (c) what you could not verify yourself.

Do not begin the next milestone. Do not refactor anything from a previous one, even if you
would do it differently now. Do not update PLAN.md status — the human does that on acceptance.
