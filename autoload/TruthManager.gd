extends Node
## TruthManager — the JUDGEMENT engine.
##
## Sole responsibility: apply the RULES around memories (accept/deny/cheat),
## move Truth Level, track which memories are collected/resolved, and broadcast
## consequences. Raw storage lives in GameState; this is the logic layer.
## See docs/05_GAMEPLAY_SYSTEMS.md §3-4 and docs/10_TECH_ARCHITECTURE.md §3.

enum Band { DENIAL, NEUTRAL, ACCEPTANCE }

signal memory_resolved(id: String, accepted: bool)
signal band_changed(band: Band)

const MIN_TRUTH: int = -100
const MAX_TRUTH: int = 100
const DENIAL_MAX: int = -25   # <= this -> DENIAL
const ACCEPT_MIN: int = 25    # >= this -> ACCEPTANCE

var _band: Band = Band.NEUTRAL


func _ready() -> void:
	_band = _compute_band(GameState.truth_level)


func get_truth() -> int:
	return GameState.truth_level


func get_band() -> Band:
	return _band


## True once a memory has been resolved (accepted or denied).
func is_resolved(id: String) -> bool:
	return GameState.collected_memories.has(id)


## Resolve a memory. `accepted` = ACCEPT (truth+), else DENY (truth-).
## `weight` is the memory's magnitude. Returns false if already resolved.
func resolve_memory(id: String, accepted: bool, weight: int) -> bool:
	if is_resolved(id):
		return false
	GameState.collected_memories.append(id)
	GameState.memory_choices[id] = accepted   # record choice for the Journal
	var delta := weight if accepted else -weight
	_change_truth(delta)
	memory_resolved.emit(id, accepted)
	return true


## Returns true/false if the memory was accepted/denied, or `default` if unknown.
func was_accepted(id: String, default: bool = false) -> bool:
	return GameState.memory_choices.get(id, default)


## Cheating (forcing a shortcut) erodes Truth, tallies toward the ending gate,
## and summons The Inspector (via EventBus). See docs/12_STORY_CONTENT_PLAN §4-5.
func register_cheat(amount: int = 10) -> void:
	_change_truth(-absi(amount))
	GameState.cheat_count += 1
	EventBus.cheat_registered.emit(GameState.cheat_count)


func _change_truth(delta: int) -> void:
	var new_value: int = clampi(GameState.truth_level + delta, MIN_TRUTH, MAX_TRUTH)
	if new_value == GameState.truth_level:
		return
	GameState.truth_level = new_value
	EventBus.truth_level_changed.emit(new_value)
	var new_band := _compute_band(new_value)
	if new_band != _band:
		_band = new_band
		band_changed.emit(_band)


func _compute_band(value: int) -> Band:
	if value <= DENIAL_MAX:
		return Band.DENIAL
	elif value >= ACCEPT_MIN:
		return Band.ACCEPTANCE
	return Band.NEUTRAL
