extends Area2D
## PuzzleConsole — the interactable "start button" for a SequencePuzzle. Forwards
## the interactable contract to its parent puzzle (composition). Duck-typed.

@export var verb: String = "Start the memory"
var enabled: bool = true

@onready var _puzzle: Node = get_parent()


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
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
	if _puzzle and _puzzle.has_method("interact"):
		_puzzle.interact()
