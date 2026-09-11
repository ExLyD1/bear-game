extends Node
## GameState — the live game data of Bear Camp and the only thing allowed to mutate it.
##
## Autoload name: GameState (registered by the human in Project Settings -> Autoload,
## after Config and Events — this script reads both of them as globals).
##
## Fields mirror the save model in docs/02-architecture.md one-for-one. Systems read
## them, but never write them: every change goes through a public method below that
## validates first and then emits on the Events bus. GameState never renders, never
## knows about scenes and never calls get_node().
##
## Defaults come from Config wherever Config owns the number. The handful of defaults
## below are structural parts of the save schema (an empty wallet, a neutral prestige
## multiplier), not tunables — they intentionally do not live in Config.

## Save-model defaults Config does not own.
const DEFAULT_MONEY: int = 0
const DEFAULT_COOKED_STOCK: int = 0
const DEFAULT_COUNTER: int = 0                  # worker counts and stats both start here
const DEFAULT_GLOBAL_MULTIPLIER: float = 1.0    # identity element of the prestige multiplier
const DEFAULT_LAST_SEEN_UNIX: int = 0           # "never seen"; SaveManager stamps it in M6

## Structural floor, not a tunable: a capacity of zero would make the loop unplayable.
## The capacity upgrade curve itself belongs to Config.CARRY when M5 lands.
const MIN_CAPACITY: int = 1

## Save-model schema keys. Used to build the nested dictionaries and to validate input,
## so the shape of the save file is declared exactly once.
const WORKER_KINDS: Array[String] = ["hunter", "hauler"]
const STAT_KEYS: Array[String] = ["bears_killed", "meat_sold", "playtime_sec"]

## GameState does not own the carried meat count — carry.gd does, from M2 onwards.
## When capacity changes here we still have to fill the `cur` argument of
## Events.capacity_changed, so we send this placeholder; carry.gd re-emits the pair
## with the authoritative carried count whenever the stack itself changes.
const CARRIED_NOT_TRACKED: int = 0

var version: int                              # Config.SAVE.version
var money: int                                # DEFAULT_MONEY
var capacity: int                             # Config.CARRY.start_capacity
var walk_speed: float                         # Config.PLAYER.walk_speed
var owned_pads: Array[String]                 # empty until a pad is bought (M5)
var workers: Dictionary[String, int]          # WORKER_KINDS -> DEFAULT_COUNTER
var cooked_stock: int                         # DEFAULT_COOKED_STOCK
var global_multiplier: float                  # DEFAULT_GLOBAL_MULTIPLIER
var last_seen_unix: int                       # DEFAULT_LAST_SEEN_UNIX
var stats: Dictionary[String, int]            # STAT_KEYS -> DEFAULT_COUNTER


func _init() -> void:
	_apply_defaults()


## --- Money ---------------------------------------------------------------

## Adds earnings to the wallet. Non-positive amounts are a caller bug: spending
## goes through spend(), so they are refused instead of silently draining money.
func add_money(amount: int) -> void:
	if amount <= 0:
		push_warning("GameState.add_money ignored a non-positive amount: %d" % amount)
		return
	money += amount
	Events.money_changed.emit(money)


## Takes money out of the wallet. Returns false and mutates nothing when the amount
## is not positive or the wallet is short — callers (buy pads, upgrades) branch on it.
func spend(amount: int) -> bool:
	if amount <= 0:
		push_warning("GameState.spend refused a non-positive amount: %d" % amount)
		return false
	if money < amount:
		return false
	money -= amount
	Events.money_changed.emit(money)
	return true


## --- Carry capacity ------------------------------------------------------

## Sets the carry capacity to an absolute value. Ignores values below MIN_CAPACITY
## and no-ops (no signal) when the value is unchanged.
func set_capacity(value: int) -> void:
	if value < MIN_CAPACITY:
		push_warning("GameState.set_capacity refused %d, minimum is %d" % [value, MIN_CAPACITY])
		return
	if value == capacity:
		return
	capacity = value
	Events.capacity_changed.emit(CARRIED_NOT_TRACKED, capacity)


## Relative capacity change, for upgrade pads. Delegates its validation to set_capacity.
func add_capacity(delta: int) -> void:
	if delta == 0:
		return
	set_capacity(capacity + delta)


## --- Buy pads ------------------------------------------------------------

## Records a pad as permanently owned. Does NOT charge for it: buy_pad.gd drains the
## price through spend() while the player stands on the pad and calls this on full.
## Returns false for an empty id or a pad that is already owned (no duplicate signal).
func purchase_pad(id: String) -> bool:
	if id.is_empty():
		push_warning("GameState.purchase_pad refused an empty pad id")
		return false
	if owned_pads.has(id):
		return false
	owned_pads.append(id)
	Events.pad_purchased.emit(id)
	return true


## --- Workers -------------------------------------------------------------

## Hires one worker of `kind`. Returns false for a kind outside WORKER_KINDS.
## Like purchase_pad, this does not charge — the caller spends first.
func add_worker(kind: String) -> bool:
	if not workers.has(kind):
		push_warning("GameState.add_worker refused an unknown worker kind: %s" % kind)
		return false
	workers[kind] = workers[kind] + 1
	Events.worker_hired.emit(kind)
	return true


## --- Persistence ---------------------------------------------------------

## The save model of docs/02-architecture.md, as plain JSON-safe values.
## Nested containers are copied so SaveManager can never alias live state.
func to_dict() -> Dictionary:
	var pads: Array = []
	for pad_id: String in owned_pads:
		pads.append(pad_id)
	return {
		"version": version,
		"money": money,
		"capacity": capacity,
		"walk_speed": walk_speed,
		"owned_pads": pads,
		"workers": _plain_copy(workers),
		"cooked_stock": cooked_stock,
		"global_multiplier": global_multiplier,
		"last_seen_unix": last_seen_unix,
		"stats": _plain_copy(stats),
	}


## Replaces the whole state from a parsed save file. Every field falls back to its
## default when missing or malformed (JSON gives numbers back as floats, so values are
## coerced), then the full state is re-emitted so listeners refresh after a load.
func from_dict(data: Dictionary) -> void:
	version = int(data.get("version", int(Config.SAVE["version"])))
	money = maxi(DEFAULT_MONEY, int(data.get("money", DEFAULT_MONEY)))
	capacity = maxi(MIN_CAPACITY, int(data.get("capacity", int(Config.CARRY["start_capacity"]))))
	walk_speed = float(data.get("walk_speed", float(Config.PLAYER["walk_speed"])))
	owned_pads = _string_array(data.get("owned_pads", []))
	workers = _counters(data.get("workers", {}), WORKER_KINDS)
	cooked_stock = maxi(DEFAULT_COOKED_STOCK, int(data.get("cooked_stock", DEFAULT_COOKED_STOCK)))
	global_multiplier = float(data.get("global_multiplier", DEFAULT_GLOBAL_MULTIPLIER))
	last_seen_unix = maxi(DEFAULT_LAST_SEEN_UNIX, int(data.get("last_seen_unix", DEFAULT_LAST_SEEN_UNIX)))
	stats = _counters(data.get("stats", {}), STAT_KEYS)
	_emit_full_state()


## Back to a fresh save: used by the "new game" path and by tests.
func reset_to_defaults() -> void:
	_apply_defaults()
	_emit_full_state()


## --- Internals -----------------------------------------------------------

func _apply_defaults() -> void:
	version = int(Config.SAVE["version"])
	money = DEFAULT_MONEY
	capacity = int(Config.CARRY["start_capacity"])
	walk_speed = float(Config.PLAYER["walk_speed"])
	owned_pads = []
	workers = _counters({}, WORKER_KINDS)
	cooked_stock = DEFAULT_COOKED_STOCK
	global_multiplier = DEFAULT_GLOBAL_MULTIPLIER
	last_seen_unix = DEFAULT_LAST_SEEN_UNIX
	stats = _counters({}, STAT_KEYS)


## Announces the values listeners cache, after a wholesale state replacement.
func _emit_full_state() -> void:
	Events.money_changed.emit(money)
	Events.capacity_changed.emit(CARRIED_NOT_TRACKED, capacity)


## Builds a counter dictionary containing exactly `keys`, ignoring unknown keys in
## `source` and clamping negatives away.
func _counters(source: Variant, keys: Array[String]) -> Dictionary[String, int]:
	var raw: Dictionary = source if source is Dictionary else {}
	var out: Dictionary[String, int] = {}
	for key: String in keys:
		out[key] = maxi(DEFAULT_COUNTER, int(raw.get(key, DEFAULT_COUNTER)))
	return out


func _string_array(source: Variant) -> Array[String]:
	var out: Array[String] = []
	if not source is Array:
		return out
	for value: Variant in source as Array:
		out.append(String(value))
	return out


func _plain_copy(source: Dictionary[String, int]) -> Dictionary:
	var out: Dictionary = {}
	for key: String in source:
		out[key] = source[key]
	return out
