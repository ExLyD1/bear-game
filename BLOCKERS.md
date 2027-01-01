# Blockers

What is stuck, what was tried, what the evidence says, and which fallback is in use. Empty is good.

- 2026-12-28, `python3 tools/gate.py phase` fails after phase 2 because the smoke report still has `first_purchase_s=9999` and `trip_median_s=0`. Those need pads and the carry trip, which start in phases 3 to 5. `tools/gate.py` was left unchanged. The phase gate will be run again once purchases and trips exist.
- 2027-01-01, `python3 tools/gate.py phase` still fails on `first_purchase_s=9999`. The smoke trip median is now 17.28 s, inside 12 to 45, with `stuck_events` 0 and `script_errors` 0. Pads do not exist until phase 5, so the purchase check cannot pass yet. `tools/gate.py` was left unchanged.
