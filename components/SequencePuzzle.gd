class_name SequencePuzzle
extends Node2D
## SequencePuzzle (PZ-01, minigame) — a "remember the pattern" game themed as
## recovering a memory. Four pads light up in a growing sequence; the player must
## repeat it by walking onto / interacting with the pads in order. Complete the
## sequence to solve → reward (a flag + optional clue/key).
##
## Self-contained: owns its pads, runs its own show/input loop, pauses nothing.
## Interacting with the central console starts/restarts the round.
## See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-01) and blueprint doc 15.

signal solved()

@export var verb: String = "Start the memory"
@export var enabled: bool = true
## Length of the target sequence (difficulty).
@export var sequence_length: int = 4
## Flag set when solved.
@export var solve_flag: String = "pz01_solved"
## Optional extra flag granted on solve (e.g. "has_office_key" — the reward).
@export var reward_flag: String = ""
## Whisper shown on solve.
@export_multiline var solve_message: String = "The pattern locks into place. A memory surfaces — and something clicks open nearby."

enum State { IDLE, SHOWING, INPUT, DONE }

var _state: int = State.IDLE
var _sequence: Array[int] = []
var _input_index: int = 0
var _pads: Array[Polygon2D] = []
var _console: Area2D

const PAD_ON := Color(0.5, 0.75, 0.85, 1.0)
const PAD_OFF := Color(0.2, 0.24, 0.28, 1.0)
const FLASH_TIME := 0.5
const GAP_TIME := 0.25


func _ready() -> void:
	# Collect the 4 pad visuals + their touch areas.
	for i in range(4):
		var pad: Polygon2D = get_node_or_null("Pad%d/Visual" % i)
		if pad:
			pad.color = PAD_OFF
			_pads.append(pad)
		var area: Area2D = get_node_or_null("Pad%d" % i)
		if area:
			area.body_entered.connect(_on_pad_touched.bind(i))
	# The console is the interactable that starts the game.
	_console = get_node_or_null("Console")
	if _console == null:
		push_warning("SequencePuzzle: no Console child.")


# --- Called by the PuzzleConsole child when the player interacts --------------
func interact() -> void:
	if not enabled or _state == State.DONE:
		return
	if _state == State.IDLE or _state == State.INPUT:
		_start_round()


func _start_round() -> void:
	_sequence.clear()
	for i in range(sequence_length):
		_sequence.append(randi() % 4)
	_input_index = 0
	EventBus.note_requested.emit(
		"Memory Pattern",
		"Watch the pads light up, then step on them in the SAME order. Get it right to unlock the memory."
	)
	await get_tree().create_timer(0.4).timeout
	await _show_sequence()


func _show_sequence() -> void:
	_state = State.SHOWING
	for idx in _sequence:
		_flash_pad(idx)
		await get_tree().create_timer(FLASH_TIME).timeout
		_pads[idx].color = PAD_OFF
		await get_tree().create_timer(GAP_TIME).timeout
	_state = State.INPUT


func _flash_pad(idx: int) -> void:
	if idx < _pads.size():
		_pads[idx].color = PAD_ON


func _on_pad_touched(body: Node, idx: int) -> void:
	if _state != State.INPUT or not (body is Player):
		return
	# Brief feedback flash.
	_flash_pad(idx)
	get_tree().create_timer(0.2).timeout.connect(func():
		if idx < _pads.size() and _state == State.INPUT:
			_pads[idx].color = PAD_OFF
	)
	# Check against the expected step.
	if idx == _sequence[_input_index]:
		_input_index += 1
		if _input_index >= _sequence.size():
			_win()
	else:
		_fail()


func _win() -> void:
	_state = State.DONE
	enabled = false
	for p in _pads:
		p.color = PAD_ON
	GameState.set_flag(solve_flag)
	if reward_flag != "":
		GameState.set_flag(reward_flag)
	solved.emit()
	EventBus.note_requested.emit("Memory Pattern — SOLVED", solve_message)


func _fail() -> void:
	_state = State.IDLE
	_input_index = 0
	for p in _pads:
		p.color = PAD_OFF
	EventBus.note_requested.emit("Memory Pattern", "Wrong order. The pattern scatters. Interact with the console to try again.")
