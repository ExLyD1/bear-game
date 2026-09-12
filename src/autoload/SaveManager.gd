extends Node
## SaveManager — M0 STUB. Persistence is implemented in M6, not here.
##
## Autoload name: SaveManager (registered by the human in Project Settings -> Autoload,
## LAST — after Config, Events and GameState, because M6 will read Config.SAVE and call
## GameState.to_dict() / GameState.from_dict() while it boots).
##
## Owns (per the autoload table in docs/02-architecture.md): load on boot, autosave on a
## timer and on NOTIFICATION_APPLICATION_PAUSED, offline-earnings calculation, and schema
## migration by `version`. Gameplay code never calls into it except save_now().
##
## Everything below is a no-op with a fixed signature. The signatures are declared now so
## that M6 fills in bodies only — no caller has to change when persistence lands.
## This file deliberately contains NO file I/O, NO JSON, NO timers and NO notification
## handling at M0. Do not add them before M6; do not add Config.SAVE keys for them either.
##
## Naming note: GDScript has a global load() function, so the loader is load_game().

## The save file path is fixed by docs/02-architecture.md ("Save model (user://save.json)").
## Declared here at M0 so M6 and the tests share one spelling of it.
const SAVE_PATH: String = "user://save.json"


## Loads the save file into GameState and applies offline progress.
## Returns true when an existing save was restored, false when the game started fresh.
## M0: always returns false — no file is ever read, GameState keeps its constructor defaults.
func load_game() -> bool:
	# TODO(M6): read SAVE_PATH with FileAccess, JSON.parse_string the contents, migrate the
	# dictionary by its "version" field up to Config.SAVE.version, hand the result to
	# GameState.from_dict(), then grant offline earnings for (now - last_seen_unix) seconds
	# clamped to Config.SAVE.offline_cap_sec. On a missing or corrupt file, call
	# GameState.reset_to_defaults() and return false. Start the autosave timer here.
	return false


## Writes the current GameState to disk immediately. The only entry point gameplay code
## is allowed to call (end of a deposit, after a pad purchase, on pause).
## Returns true when the file was written. M0: always returns false — nothing is written.
func save_now() -> bool:
	# TODO(M6): stamp GameState.last_seen_unix with Time.get_unix_time_from_system(), take
	# GameState.to_dict(), JSON.stringify it and write it to SAVE_PATH via FileAccess —
	# write to a temporary file and rename, so a kill mid-write cannot corrupt the save.
	return false


## Android kills apps without warning, so the save point is pause, not quit.
func _notification(_what: int) -> void:
	# TODO(M6): on NOTIFICATION_APPLICATION_PAUSED (and NOTIFICATION_WM_CLOSE_REQUEST on
	# desktop), call save_now(). No behaviour at M0 — this handler is intentionally empty.
	pass
