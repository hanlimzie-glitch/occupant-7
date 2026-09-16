class_name CodeLock
extends Area2D
## CodeLock — a locked container/door opened by entering a code (honest) or forced
## (cheat → Inspector). Reusable for safes, keypads, padlocks. On success it sets a
## story flag and/or opens a linked memory. Duck-typed interactable.
## See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-04) and docs/15_ACT1_FULL_BLUEPRINT.md.

signal unlocked(honest: bool)

@export var verb: String = "Examine lock"
@export var enabled: bool = true
## The correct code (string compare; keeps leading zeros, e.g. "0347").
@export var code: String = "0347"
## Optional: assemble the correct code from collected clue ids (concatenated in
## order). If any listed clue is missing, the lock can't be solved honestly yet
## (player must find the fragments first). Empty = use the static `code` above.
@export var code_from_clues: Array[String] = []
## Hint appended when clue-based and fragments are still missing.
@export var missing_clue_hint: String = "Some digits are still missing. Find them first."
## Story flag set when opened (either way).
@export var open_flag: String = ""
## Optional: flag set the FIRST time the player interacts (before solving), used
## to reveal an objective (e.g. "found_records_cabinet"). Empty = none.
@export var reveal_flag: String = ""
## Optional: a memory to open right after unlocking (e.g. the safe reveals the
## Envelope). If set, its flashback/choice plays once the lock opens.
@export var memory_on_unlock: MemoryFragment
## Hint shown in the code UI (diegetic nudge, not the answer).
@export var hint: String = "Four digits."
## Allow a cheat "force" option (fast, summons Inspector). Some locks can't be forced.
@export var forceable: bool = true
@export var cheat_penalty: int = 12

var _opened: bool = false


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_safe")


func focus() -> void:
	if enabled and not _opened:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled or _opened:
		return
	if reveal_flag != "" and not GameState.has_flag(reveal_flag):
		GameState.set_flag(reveal_flag)
	EventBus.codelock_requested.emit(self)


## The effective correct code — assembled from clues if configured, else static.
func get_effective_code() -> String:
	if code_from_clues.is_empty():
		return code
	var assembled := ""
	for cid in code_from_clues:
		assembled += GameState.get_clue(cid, "")
	return assembled


## Whether all required clue fragments have been collected.
func has_all_clues() -> bool:
	for cid in code_from_clues:
		if not GameState.has_clue(cid):
			return false
	return true


## Called by the CodeLock UI with the player's entered digits.
func submit_code(entered: String) -> bool:
	if entered == get_effective_code() and (code_from_clues.is_empty() or has_all_clues()):
		_open(true)
		return true
	return false


## Called by the CodeLock UI if the player chooses to force it.
func force_open() -> void:
	if not forceable:
		return
	TruthManager.register_cheat(cheat_penalty)
	_open(false)


func _open(honest: bool) -> void:
	if _opened:
		return
	_opened = true
	enabled = false
	if open_flag != "":
		GameState.set_flag(open_flag)
	unlocked.emit(honest)
	EventBus.emit_interactable_used(self)
	# Reveal a memory (e.g. the Envelope inside the safe), if configured.
	if memory_on_unlock and not TruthManager.is_resolved(memory_on_unlock.id):
		# Small delay so the CodeLock UI can close first.
		await get_tree().create_timer(0.2).timeout
		EventBus.memory_opened.emit(memory_on_unlock, null)
