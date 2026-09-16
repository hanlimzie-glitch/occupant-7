class_name MatchPuzzle
extends Area2D
## MatchPuzzle (PZ-05 "Mailroom") — a deduction minigame: match residents to their
## mailboxes by cycling each slot to the correct name using clues. Simplified to a
## sequence-of-choices lock: interacting cycles the "current guess"; when all slots
## match the solution the puzzle solves. Themed as sorting the dead's mail.
## Duck-typed interactable. See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-05).

signal solved()

@export var verb: String = "Sort the mail"
@export var enabled: bool = true
## Ordered correct answers (indices 0..options-1) the player must set per slot.
@export var solution: Array[int] = [2, 0, 3, 1]
@export var options_per_slot: int = 4
## Names shown when cycling (flavor). Length should be >= options_per_slot.
@export var names: Array[String] = ["Nunez", "Price", "Hollis", "Reyes"]
@export var solve_flag: String = "pz05_solved"
## Optional clue/flag granted on solve.
@export var reward_flag: String = ""
@export_multiline var solve_message: String = "The names slot into place. The right mail in the right box, at last. A drawer beneath the boxes clicks open."

var _guess: Array[int] = []
var _slot: int = 0
var _solved: bool = false


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false
	_guess = []
	for i in range(solution.size()):
		_guess.append(0)


func focus() -> void:
	if enabled and not _solved:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled or _solved:
		return
	# Cycle the CURRENT slot. If it lands on the correct name, lock it and move on.
	_guess[_slot] = (_guess[_slot] + 1) % options_per_slot
	var current_name := _name_for(_guess[_slot])
	if _guess[_slot] == solution[_slot]:
		# Correct — lock this slot, advance.
		_slot += 1
		if _slot >= solution.size():
			_win()
			return
		EventBus.note_requested.emit(
			"The Mailboxes",
			"\"%s\" — that one's right. It clicks into place.\nNow box %d of %d. Keep cycling to find the right name." % [
				current_name, _slot + 1, solution.size()]
		)
	else:
		EventBus.note_requested.emit(
			"The Mailboxes",
			"Box %d of %d shows \"%s\". Not right. Interact again to cycle to the next name.\n(Clues to who lived where are in letters around the building.)" % [
				_slot + 1, solution.size(), current_name]
		)
	EventBus.emit_interactable_used(self)


func _name_for(idx: int) -> String:
	return names[idx] if idx < names.size() else "?"


func _win() -> void:
	_solved = true
	enabled = false
	GameState.set_flag(solve_flag)
	if reward_flag != "":
		GameState.set_flag(reward_flag)
	solved.emit()
	EventBus.note_requested.emit("The Mailboxes — SOLVED", solve_message)
	EventBus.emit_interactable_used(self)
