extends Area2D
## FinalDoor — the climax of Act 3. Interacting presents the last choice:
## OPEN (face Mia & the truth) or TURN BACK (flee once more). Sets
## GameState.final_choice, then hands off to the ending flow (EndingResolver → N4).
## Duck-typed interactable. See docs/12_STORY_CONTENT_PLAN §3-4.

signal decided(choice: String)

@export var verb: String = "The door to Unit 7"
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false


func focus() -> void:
	if enabled:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled:
		return
	EventBus.final_choice_requested.emit(self)


## Called by the FinalChoice UI once the player decides.
func commit(choice: String) -> void:
	if not enabled:
		return
	enabled = false
	GameState.final_choice = choice
	decided.emit(choice)
	EventBus.emit_interactable_used(self)
