class_name SongPuzzle
extends Area2D
## SongPuzzle (PZ-07 "The Song") — an OPTIONAL memory puzzle. A broken music box
## in the lobby. The player must play back a FIXED tune by cycling the crank to
## the right note, one step at a time. Deterministic (fixed `solution`) so it's
## guidable; no timers (avoids the old flashing-sequence bug).
##
## Interaction model (robust, like MatchPuzzle): each interact plays the NEXT
## note in the box's current guess. Pressing when the note matches the next
## required note locks it and advances; a wrong note resets to the start with a
## soft, unpunishing message. The tune's clue lives on Mia + a nearby note.
## Duck-typed interactable. See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-07).

signal solved()

@export var verb: String = "The music box"
@export var enabled: bool = true
## The tune as note indices (0..notes-1). Fixed → guide can print it.
@export var solution: Array[int] = [0, 0, 2, 1, 2, 3]
@export var note_count: int = 4
## Human-readable note names for feedback (low..high).
@export var note_names: PackedStringArray = ["low", "mid", "high", "top"]
@export var solve_flag: String = "pz07_solved"
## Optional: revealed-objective flag set on first interact.
@export var reveal_flag: String = "heard_song"
## Optional reward memory opened on solve.
@export var reward_fragment: MemoryFragment
@export_multiline var solve_message: String = "The music box finds the tune. The little melody spills out — the same one she hums — and for a moment the building holds its breath."

var _guess_note: int = 0   # the note the crank is currently resting on
var _step: int = 0         # how many correct notes locked in so far
var _solved: bool = false


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_musicbox")
	if GameState.has_flag(solve_flag):
		_solved = true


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
	if reveal_flag != "" and not GameState.has_flag(reveal_flag):
		GameState.set_flag(reveal_flag)
	# Cycle the crank to the next note.
	_guess_note = (_guess_note + 1) % note_count
	var want: int = solution[_step]
	if _guess_note == want:
		_step += 1
		if _step >= solution.size():
			_win()
			return
		EventBus.note_requested.emit(
			"The Music Box",
			"A clear note — \"%s\" — and it holds. %d of %d notes played.\nKeep cranking to reach the next note of the tune." % [
				_name(_guess_note), _step, solution.size()]
		)
	else:
		# Not the next note. If we've made progress, a wrong note scatters it.
		if _step > 0:
			_step = 0
			EventBus.note_requested.emit(
				"The Music Box",
				"\"%s\" — wrong. The tune collapses into noise. Start again from the first note." % _name(_guess_note)
			)
		else:
			EventBus.note_requested.emit(
				"The Music Box",
				"The crank rests on \"%s\". Not the first note of her tune. Crank again to change it." % _name(_guess_note)
			)


func _name(idx: int) -> String:
	return note_names[idx] if idx < note_names.size() else str(idx)


func _win() -> void:
	_solved = true
	enabled = false
	GameState.set_flag(solve_flag)
	solved.emit()
	EventBus.note_requested.emit("The Music Box — SOLVED", solve_message)
	if reward_fragment and not TruthManager.is_resolved(reward_fragment.id):
		await get_tree().create_timer(0.2).timeout
		EventBus.memory_opened.emit(reward_fragment, null)
