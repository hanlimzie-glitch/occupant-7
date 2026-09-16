extends Node
## ShiftManager — the signature mechanic driver.
##
## Sole responsibility: pick the next LevelState (deterministically, from truth
## band + act + flags) and broadcast it. It does NOT touch the scene tree; the
## active Level listens to `shift_applied` and reconfigures itself.
## See docs/02_WORLD_BIBLE.md §2 and docs/05_GAMEPLAY_SYSTEMS.md §2.

signal shift_applied(state: LevelState)

const STATE_PATHS := {
	"denial": "res://data/levels/state_denial.tres",
	"neutral": "res://data/levels/state_neutral.tres",
	"acceptance": "res://data/levels/state_acceptance.tres",
}

var _states: Dictionary = {}       # id -> LevelState
var current_state: LevelState = null


func _ready() -> void:
	for id in STATE_PATHS:
		var res := load(STATE_PATHS[id]) as LevelState
		if res:
			_states[id] = res
		else:
			push_error("ShiftManager: could not load state '%s'" % id)


## Chooses the state that matches the current truth band. Deterministic — never
## random (a Shift always has a reason). Extended by act/flags later.
func select_state_for_current() -> LevelState:
	var band := TruthManager.get_band()
	var id := "neutral"
	match band:
		TruthManager.Band.DENIAL:
			id = "denial"
		TruthManager.Band.ACCEPTANCE:
			id = "acceptance"
		_:
			id = "neutral"
	return _states.get(id, null)


## Triggers a Shift (called on sleep, threshold, act change). Applies + broadcasts.
func perform_shift() -> void:
	var state := select_state_for_current()
	if state == null:
		push_warning("ShiftManager: no state to apply.")
		return
	current_state = state
	GameState.current_shift_state = state.id
	EventBus.shift_started.emit(state.id)
	shift_applied.emit(state)
