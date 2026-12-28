extends Node
## Events — the global signal bus for Bear Camp.
##
## Autoload name: Events (registered by the human in Project Settings -> Autoload).
## Signals only. No state, no fields, no helper methods, no _ready() logic.
## Emitters call Events.<signal>.emit(...); listeners call Events.<signal>.connect(...).
##
## Systems never hold a reference to another system and never get_node() across the
## tree — every cross-system message goes through one of the signals below.
## SPEC.md 9.3 is the list. Add a signal here and in tests/test_smoke.gd together.
##
## Signals for later milestones are declared now and stay unused until their
## milestone lands; a declared-but-unemitted signal costs nothing.


## M1 — bear field and combat (src/systems/bear_field.gd, src/systems/combat.gd).
## bear_hit carries the bear node so feedback can flash the hit target;
## pos is the world-space impact point for floating damage text and particles.
signal bear_hit(bear: Node3D, pos: Vector3)

## Emitted once per bear death, at the bear's world position (meat spawn origin).
signal bear_died(pos: Vector3)

## Emitted when a pooled bear appears or climbs back out. kind is "polar", "scarred" or "giant".
signal bear_spawned(kind: String, pos: Vector3)

## Emitted when the hunter starts an automatic swing.
signal swing_started


## M2/M3 — meat pickups and the carry stack (src/systems/carry.gd).
## meat_spawned carries the pooled meat node that was just made visible.
signal meat_spawned(meat: Node3D)

## count is the new carried total after the pickup, not the delta.
signal meat_collected(count: int)

## count is the carried total, capacity is the current carry limit.
signal stack_changed(count: int, capacity: int)

## The stack just reached capacity. Meat on the ground stays there.
signal stack_full

## count is how many pieces were handed over at the campfire in this deposit.
signal meat_deposited(count: int)


## M4/M6 — GameState change notifications. GameState is the only emitter.
## value is the new money total.
signal money_changed(value: int)

## cur is the carried count, max_value is the current carry capacity.
## The parameter is max_value, not max: "max" is a GDScript global function and
## shadowing it inside a signal callback is a warning and a real footgun.
signal capacity_changed(cur: int, max_value: int)


## M5 — buy pads (src/systems/buy_pad.gd).
## id is the pad id from Config.PADS; cost is its full price, for the HUD prompt.
signal pad_entered(id: String, cost: int)

## The player stepped off the pad; partial progress stays in memory for the session.
signal pad_left(id: String)

## The pad is fully paid for: reveal the structure and persist the id.
signal pad_purchased(id: String)


## M4 — cooking and customers (src/systems/cooking.gd, src/systems/customer_queue.gd).
## stock is the new cooked-meat total on the rack.
signal cooked_ready(stock: int)

## amount is the money paid; pos is where to pop the floating +N label.
signal customer_paid(amount: int, pos: Vector3)


## M7 — workers (src/systems/worker.gd).
## kind is the worker type id, e.g. "hunter" or "hauler".
signal worker_hired(kind: String)
