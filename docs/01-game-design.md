# 01 — Game design

This is the finished design. Sessions build it; they do not redesign it. If something here turns
out to be wrong in playtesting, the human changes this file first, then the code.

## Where the concept comes from

The reference screenshots are Whiteout Survival user-acquisition ads — a chop-wood / stack-carry /
fenced-camp minigame that does not exist in that game. Underneath the snow skin it is the
**arcade-idle** genre (My Mini Mart, My Perfect Hotel, Pizza Ready, Farm Land, Pro Builder).
Its rules are strict and everything below follows from them:

- **Movement is the only verb.** Attack, collect, deposit, sell, buy — all fire on proximity.
- **Inventory lives on the avatar.** The meat pile on your back *is* the capacity bar.
- **Prices are objects in the world.** A buy pad is a patch of ground with a price that drains while you stand on it.
- **First reward inside five seconds.**

The ads also give us the spatial grammar for free: **bears outside the fence, camp inside it.**
Danger and reward on one side, safety and progress on the other. The fence is what the player
pushes outward. This is also the store screenshot.

## Core fantasy

You are one person with a spear in a snowfield, and by the end of the session you are standing in
the middle of an operation that runs without you. The fantasy is *watching something you built
start working*. The moment a hired hunter drags in a bear you did not touch is the emotional peak
of session one; every earlier system exists to set it up.

## Core loop (25–40 seconds)

1. Walk at bears (they are outside the fence)
2. Auto-swing on proximity; AOE hits every bear in radius
3. Bears die in 3 hits, meat pops out with physics
4. Walk over meat → it arcs onto your back and stacks visibly, capped by capacity
5. Walk to the campfire → stack drains one piece at a time
6. Stand on a buy pad → cost drains → structure appears

One round trip must be 25–40 s at minute 1, 10 and 25. When capacity rises, the bear field gets
denser or moves out; when a station unlocks, it goes *near the bears it serves*, not at camp
centre. A trip over a minute of pure walking is a broken game regardless of the numbers.

## Bears are not enemies

The bear is a **resource node with hit points**. It does not attack, the player has no health,
nobody dies. The moment bears threaten the player we own a combat game (health, death, respawn,
balance). Danger returns later as one contained thing: the Grizzly field (post-MVP).

Bear feel: 3 hits, flinch on each, chunky death (ragdoll-ish pop, meat bursting outward),
respawn on a 6–8 s timer with an anticipation cue (snow puff, then bear). Never an empty field.

## Resource economy — two currencies

| Resource | Where it lives | Job |
|---|---|---|
| Raw meat | Physically on the player's back, capacity-capped | Pacing. Scarcity is felt as walking, not as a number |
| Money | One int in `GameState` | Progress. Everything permanent costs money |

Chain: **bear → raw meat → campfire (time) → cooked meat → customer pays → money → buy pads →
more bears reachable / meat worth more / other hands do the work.**

The campfire is a throughput ceiling. That is what makes "buy a second campfire" feel like
solving a problem instead of buying a bigger number. No wood, no stone, no third currency.

Later (not MVP): a bear rolls *Prime* (3×, ~6%) or *Golden* (10×, ~0.5%). One field on the meat
object plus a colour swap. Design the meat resource so this fits.

## Progression by the minute

| Time | What is happening | Unlocks |
|---|---|---|
| 0:00–0:10 | Walk at the only thing on screen. It dies. Meat sticks to your back. | — |
| 0:10–2:00 | 3–4 round trips. Capacity 5 feels tight on purpose. | Capacity +5, first affordable pad |
| 2:00–10:00 | Fence pushes into a denser second field. Second campfire. Customer queue forms. | Fence #1, campfire ×2, walk speed, spear range |
| 10:00–25:00 | First hired hunter. Hauler picks up what he drops. | Hunter, hauler, cooked-meat price |
| 25:00+ | Managing bottlenecks rather than farming. | Grizzly field, 3rd worker slot, prestige (post-MVP) |

## Mobile-specific additions

**Offline earnings.** On quit store a timestamp; on launch show "While you were away your camp
earned $X" with a Claim button (cap ~2 h). Every return session gets a reward before the player
does anything. This is also where the first rewarded ad lives ("double it") — leave room in the
layout, add the button at M10.

**Session shape.** 3–8 minute sessions, many per day. The first 90 seconds of *every* session
need a reward: offline earnings, a full rack waiting to sell, a pad you can almost afford.

## Automation without making the player a spectator

1. **Workers are slower than you.** ~40% of player rate. Manual play stays optimal at the frontier.
2. **Automate the chore before the fun.** Hauler (carrying) before hunter (killing).
3. **Every automation opens a new bottleneck.** Hire a hunter → the fire backs up. Second fire → the queue backs up.

## Workers and customers

Same primitive: an NPC moving between anchor points on a fixed loop. No navmesh, no pathfinding.

- **Hunter** — patrols a bear field, kills on contact, drops meat where it falls.
- **Hauler** — kill sites → campfire, carrying a visible stack exactly like the player's (reuse the carry visual).
- **Customer** — spawns off-map, joins a queue at the counter, waits, takes cooked meat, pays, leaves.
  The queue is a status display: long line = "popular", stalled line = "cook faster".

## The base

Pre-placed and pad-unlocked. **No freeform building.** Every structure has one fixed spot, hidden
until bought; standing on its pad fades/scales it in.

MVP structures: campfire ×3 slots, meat rack, customer counter, worker hut ×2 slots, fence
expansions ×3. About twelve pads.

## Visual progression (must change every ~90 s)

- Fence expansion physically moves outward; ground swaps snow → trodden dirt (one material swap)
- Smoke over each active campfire — throughput readable from across the map
- Racks that visibly fill with cooked stock
- Workers moving — two walking NPCs make a camp look alive more than any prop
- Warm light inside the fence, cold blue outside

## Risks and their fixes

| Risk | Fix |
|---|---|
| Walking tax as the map grows | Hold 25–40 s trips. Stations next to what they serve. Cheap, frequent walk-speed upgrades |
| Capacity too generous | Start at 5. Capacity is the first and most-bought item |
| Bears feel like piñatas | 3 hits, flinch, chunky death. Feel over health-bar depth |
| Empty dead field | 6–8 s respawn with a snow-puff cue |
| Mid-game flatline | Multiplicative upgrades (capacity × speed × meat-per-bear × price), not additive |
| Solved in one session | Grizzly wall at ~25 min, then prestige (post-MVP; keep a global multiplier slot in the save) |
| Automation kills engagement | 40% worker rate, hauler first, every hire creates a bottleneck |
| Phone gets hot | 60 fps cap, one shadow light, bake the rest. A hot phone gets uninstalled |

## MVP — in

Third-person character, virtual joystick, fixed tilted follow camera · one scene (camp inside a
fence, two bear fields outside) · one bear type · proximity auto-attack with AOE · meat drops with
physics pop and walk-over collect · visible back stack capped by capacity · deposit at campfire
draining one piece at a time · campfire raw→cooked timer with a filling rack · customer queue
buying cooked meat · 6–8 buy pads (capacity ×2, walk speed, campfire #2, fence #1, hauler, hunter)
· 2 workers max · local save + offline earnings · HUD: money, capacity `x/y`, floating `+$`,
pad price labels, joystick.

## MVP — explicitly out

Player damage or death · bear aggression · multiple bear species · rarity/mutations · prestige ·
daily rewards · quests · tutorial sequence · leaderboards · cloud save · IAP · settings menu ·
music · second biome · freeform building · iOS · **ads (they come at M10 as a deliberate step).**

## The one question the MVP answers

*Does a stranger who opens this with no instructions kill a bear, carry meat and buy something
within sixty seconds — and then want to do it again?* M3 is the kill point: if the loop is not fun
with no economy at all, more systems will not fix it.
