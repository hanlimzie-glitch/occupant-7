class_name State
extends Node
## Base class for a single state in a StateMachine.
##
## Subclass this and override the callbacks you need. Return an empty string to
## stay in the current state, or a sibling state's name to request a transition.
## See docs/10_TECH_ARCHITECTURE.md §6.

var state_machine: StateMachine
var host: Node   ## The object this state controls (e.g. the Player).


## Called once when the state becomes active.
func enter() -> void:
	pass


## Called once when leaving the state.
func exit() -> void:
	pass


## Per-frame logic. Return a state name to transition, or "" to stay.
func update(_delta: float) -> String:
	return ""


## Per-physics-frame logic. Return a state name to transition, or "" to stay.
func physics_update(_delta: float) -> String:
	return ""


## Input handling. Return a state name to transition, or "" to stay.
func handle_input(_event: InputEvent) -> String:
	return ""
