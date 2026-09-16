class_name CountPuzzle
extends Area2D
## CountPuzzle (PZ-01) — the player must report how many objects are in the room.
## But while Lucidity is low, the "true" count is hidden: interacting reports a
## SHIFTING number. Only when Lucidity is high enough does it read true, letting
## the player answer correctly. Solving grants a clue (code fragment).
## Theme: you must be clear-eyed to see the truth. Duck-typed interactable.
## See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-01) and docs/15_ACT1_FULL_BLUEPRINT.md.

signal solved()

@export var verb: String = "Count the chairs"
@export var enabled: bool = true
## The real number of objects (answer).
@export var true_count: int = 4
## Lucidity at/above which the world reads true (below this it lies).
@export var clarity_threshold: float = 60.0
## Clue granted on solve.
@export var clue_id: String = "code_fragment_1"
@export var clue_value: String = "03"
## Flag set on solve.
@export var solve_flag: String = "pz01_solved"

var _solved: bool = false


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false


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
	var clear := LucidityManager.get_value() >= clarity_threshold
	if clear:
		# World reads true — the player can trust the count now.
		_solved = true
		GameState.set_flag(solve_flag)
		GameState.set_clue(clue_id, clue_value)
		EventBus.clue_found.emit(clue_id, clue_value)
		EventBus.note_requested.emit(
			"The Count — SOLVED",
			"With a clear head, the chairs hold still: exactly %d of them.\nCarved into the table, a code fragment: \"%s\".\n(Saved to your clues. Use it on the office safe.)" % [true_count, clue_value]
		)
	else:
		# Lucidity too low: the count lies (shifts every look).
		var a := true_count + randi_range(1, 3)
		var b := true_count + randi_range(-2, -1)
		EventBus.note_requested.emit(
			"The Count",
			"You count the chairs: %d. You blink — now there are %d. The number won't hold still.\nYou can't trust your eyes here. You need a CLEARER HEAD: turn on your flashlight (F) and try again." % [a, b]
		)
	EventBus.emit_interactable_used(self)
