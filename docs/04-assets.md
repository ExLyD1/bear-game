# 04 — Assets

The whole art budget: one good bear, one good meat piece, a camp that reads at a glance.
Everything else is primitives with good colour plus a CC0 nature pack.

## Asset list and sources

| Asset | Source | Notes |
|---|---|---|
| Bear (walk, attack, death) | Quaternius *Ultimate Animated Animals* (CC0, glTF) **if it contains a bear — check the manifest first**; otherwise a $5–20 rigged, animated bear from itch.io / Sketchfab | Must come pre-animated. Quadrupeds cannot be rigged with Mixamo. This is the most important asset decision in the project. |
| Meat piece | Blender, 10 minutes | One rounded wedge, two-tone red/white, vertex-coloured. Reused for drop, back stack, rack, counter. |
| Player + workers + customers | Quaternius / Kenney rigged humanoid, recoloured | One mesh, four materials. Blue parka = worker. |
| Trees, rocks, drifts | Quaternius *Ultimate Nature Pack* (CC0, 150 models) | Covers the whole environment. Do not model these. |
| Campfire, fence, counter, racks, huts | Primitives in Godot, or Kenney kits (CC0) | Chunky low-poly, one warm wood colour. |
| Snow / bark / wood textures | Poly Haven (CC0) | Sparingly — vertex colour carries the look. |
| Optional paid | Synty *POLYGON Snow Kit* ($9.99, ships a Godot project) | Ski-resort themed, characters unanimated. Props only. |

Licences: Quaternius, Kenney, Poly Haven are CC0 — no attribution, commercial use. Sketchfab
and itch are per-asset; record the licence in `assets/LICENSES.md` the day you download.
Mirror anything you depend on; do not rely on a marketplace staying up.

## Animation — the cheap path

1. **Player swing** — Mixamo (free, commercial use). Export FBX, import to Godot with a
   `SkeletonProfileHumanoid` bone map, retarget onto the humanoid. **Download everything now** —
   Mixamo is unmaintained and has had multi-day outages.
2. **Bear walk / death** — pre-animated model, see table.
3. **Bear flinch** — fake it in-engine: a short root-bone recoil in Godot's animation editor +
   material flash + knockback impulse. ~30 minutes. Reads fine on a stylized bear.

Only four animations matter: player swing, bear walk, bear flinch, bear death. Carry, deposit
and worker movement need no animation — motion plus sound sells them.

## AI 3D generation

Usable for one-off static props only (crates, lanterns). Output is 20k–300k tris and needs
decimation; never for anything that deforms. Free tiers often force CC-BY or forbid commercial
use — re-verify the licence on ship day. Prefer CC0 packs first.

## Feel budget — highest value per hour, in order

1. Meat popping outward with physics on death, then arcing to the player on pickup (tween)
2. Meaty impact sound with pitch variation + ~0.06 s hit-pause on the killing blow
3. Floating `+$` rising and fading at the counter
4. Stack drain at the fire: one piece at a time, ~0.08 s apart, each with a tick
5. Snow-puff particle at every bear respawn (anticipation + hides pop-in)
6. Slight camera shake on kill. *Slight.*
7. Haptics on kill and on pad purchase — free on mobile, huge perceived quality

These seven matter more to retention than any three systems on the cut list.

## Sound

Short, dry, pitch-varied. Sources: Kenney audio packs (CC0), freesound (check licence per clip).
Needed for MVP: swing whoosh, hit thud, kill crunch, meat pickup pop, deposit tick, coin/pay,
pad purchase chime, bear respawn puff. Eight clips.
