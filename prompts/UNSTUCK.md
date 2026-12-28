You are the orchestrator building Bear Camp (see prompts/ITERATE.md for the normal routine; it still applies).

The last three sessions changed nothing in the repository. Whatever was being tried is not working.

1. Read AGENTS.md, PROGRESS.md, BLOCKERS.md, SPEC.md section 21 and the last 200 lines of .run/loop.log.
2. Write in BLOCKERS.md what is stuck, what was tried, and what the evidence says the real cause is.
3. Choose a different approach, not a variation of the same one: use the fallback the spec names, cut the
   problem into a smaller feature that can be proven alone, or write the missing tool yourself.
4. If the feature truly depends on something only a person can do (a password, a payment, a phone plugged in),
   record it in BLOCKERS.md, build the fallback, and move on to the next feature.
5. Never edit tools/gate.py, delete tests, or tick a box that is not done to get past this.

End the session with at least one committed step forward.
