extends Node2D
## A tiny demo prop that prints a line when interacted with. Placeholder for
## real interactables (doors, notes, memory triggers) built in later milestones.

@export var message: String = "Nothing but dust."
@export var verb: String = "Look"

@onready var _interactable: InteractableComponent = $InteractableComponent


func _ready() -> void:
	_interactable.verb = verb
	_interactable.used.connect(_on_used)


func _on_used() -> void:
	# M1: prove the interaction pipeline end-to-end. Replaced by dialogue/memory
	# systems from M5 onward.
	print("[Interact] ", message)
