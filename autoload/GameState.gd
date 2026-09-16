extends Node
## GameState — raw run data + save/load.
##
## Sole responsibility: HOLD the current run's data and (de)serialize it.
## It does NOT contain gameplay rules (those live in dedicated managers such as
## the future TruthManager / LucidityManager). See docs/10_TECH_ARCHITECTURE.md §3.
##
## Kept intentionally small in M0/M1; fields grow as systems come online.

const SAVE_VERSION: int = 1
const SAVE_DIR: String = "user://saves"

# --- Run data (defaults defined in reset) -----------------------------------
var truth_level: int = 0
var current_act: int = 1
var story_flags: Dictionary = {}
## Discovered clues (id -> string value), e.g. code fragments for locks.
var clues: Dictionary = {}
var collected_memories: Array[String] = []
## Per-memory outcome: id -> true (accepted) / false (denied). Parallels
## collected_memories but records the choice for the Journal.
var memory_choices: Dictionary = {}
var player_spawn_id: String = "default"
var current_shift_state: String = "neutral"
## How many times the player cheated (forced shortcuts). Gates the secret ending.
var cheat_count: int = 0
## Final-door decision: "" (undecided) / "open" / "turn_back". Feeds ending logic.
var final_choice: String = ""
## Objectives the player has DISCOVERED (id -> true). Completion is derived from
## story_flags by ObjectiveManager, so only discovery state is stored here.
var objectives_seen: Dictionary = {}


func _ready() -> void:
	reset()


## Restores a clean slate for a brand new game.
func reset() -> void:
	truth_level = 0
	current_act = 1
	story_flags = {}
	clues = {}
	collected_memories = []
	memory_choices = {}
	player_spawn_id = "default"
	current_shift_state = "neutral"
	cheat_count = 0
	final_choice = ""
	objectives_seen = {}


func set_flag(flag: String, value: bool = true) -> void:
	var changed: bool = story_flags.get(flag, false) != value
	story_flags[flag] = value
	if changed:
		EventBus.flag_changed.emit(flag, value)


func has_flag(flag: String) -> bool:
	return story_flags.get(flag, false)


func set_clue(id: String, value: String) -> void:
	clues[id] = value


func get_clue(id: String, default: String = "") -> String:
	return clues.get(id, default)


func has_clue(id: String) -> bool:
	return clues.has(id)


# --- Serialization ----------------------------------------------------------
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"truth_level": truth_level,
		"current_act": current_act,
		"story_flags": story_flags,
		"clues": clues,
		"collected_memories": collected_memories,
		"memory_choices": memory_choices,
		"player_spawn_id": player_spawn_id,
		"current_shift_state": current_shift_state,
		"cheat_count": cheat_count,
		"final_choice": final_choice,
		"objectives_seen": objectives_seen,
		"saved_at": Time.get_datetime_string_from_system(),
	}


func from_dict(data: Dictionary) -> void:
	# Defensive reads keep old/partial saves from crashing the game.
	truth_level = int(data.get("truth_level", 0))
	current_act = int(data.get("current_act", 1))
	story_flags = data.get("story_flags", {})
	clues = data.get("clues", {})
	memory_choices = data.get("memory_choices", {})
	player_spawn_id = str(data.get("player_spawn_id", "default"))
	current_shift_state = str(data.get("current_shift_state", "neutral"))
	cheat_count = int(data.get("cheat_count", 0))
	final_choice = str(data.get("final_choice", ""))
	objectives_seen = data.get("objectives_seen", {})
	collected_memories.clear()
	for id in data.get("collected_memories", []):
		collected_memories.append(str(id))


func save_to_slot(slot: int) -> Error:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := "%s/slot_%d.json" % [SAVE_DIR, slot]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("GameState: cannot open save file for writing: %s" % path)
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return OK


func load_from_slot(slot: int) -> bool:
	var data := _read_slot(slot)
	if data.is_empty():
		return false
	from_dict(data)
	return true


func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists("%s/slot_%d.json" % [SAVE_DIR, slot])


## Reads a slot's raw dict WITHOUT applying it — for the load menu preview.
## Returns an empty dict if missing/corrupt.
func peek_slot(slot: int) -> Dictionary:
	return _read_slot(slot)


func delete_slot(slot: int) -> void:
	var path := "%s/slot_%d.json" % [SAVE_DIR, slot]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _read_slot(slot: int) -> Dictionary:
	var path := "%s/slot_%d.json" % [SAVE_DIR, slot]
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("GameState: cannot open save file for reading: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameState: corrupt save at %s" % path)
		return {}
	return parsed
