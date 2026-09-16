class_name StateMachine
extends Node
## Generic finite state machine (composition, not inheritance).
##
## Add this as a child node; add State children under it. The owner (e.g. Player)
## passes itself in so states can act on it. See docs/10_TECH_ARCHITECTURE.md §4 & §6.
##
## States are plain nodes extending `State`. Transitions happen by returning a
## state name (String) from a State callback, or by calling `transition_to()`.

signal state_changed(state_name: String)

## Name of the state to start in (must match a child node's name).
@export var initial_state: String = ""

var current_state: State
var _states: Dictionary = {}   # name (String) -> State
var _host: Node                 # The object the states control.


## Called by the host after it is ready, passing itself.
func setup(host: Node) -> void:
	_host = host
	for child in get_children():
		if child is State:
			var s: State = child
			_states[child.name] = s
			s.state_machine = self
			s.host = host
	var start := initial_state
	if start == "" and _states.size() > 0:
		start = _states.keys()[0]
	if start != "":
		_enter_state(start)


func _process(delta: float) -> void:
	if current_state:
		var next := current_state.update(delta)
		if next != "":
			transition_to(next)


func _physics_process(delta: float) -> void:
	if current_state:
		var next := current_state.physics_update(delta)
		if next != "":
			transition_to(next)


func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		var next := current_state.handle_input(event)
		if next != "":
			transition_to(next)


func transition_to(state_name: String) -> void:
	if not _states.has(state_name):
		push_warning("StateMachine: unknown state '%s'" % state_name)
		return
	if current_state and current_state.name == state_name:
		return
	_enter_state(state_name)


func _enter_state(state_name: String) -> void:
	if current_state:
		current_state.exit()
	current_state = _states[state_name]
	current_state.enter()
	state_changed.emit(state_name)
