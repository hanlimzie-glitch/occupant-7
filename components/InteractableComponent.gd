class_name InteractableComponent
extends Area2D
## Drop-in interaction hotspot (composition).
##
## Attach to any object the player can interact with. It reports focus/unfocus
## via EventBus when the player's InteractionSensor overlaps it, and fires
## `used` when the player interacts while focused.
## See docs/05_GAMEPLAY_SYSTEMS.md §8 and docs/10_TECH_ARCHITECTURE.md §4.

signal used()

## Verb shown in the prompt ("Open", "Take", "Look"). Localizable key later.
@export var verb: String = "Look"
## Whether this interactable currently accepts interaction.
@export var enabled: bool = true

var _focused: bool = false


func _ready() -> void:
	# Interactables live on the "interactable" physics layer (4) and are detected
	# by the player's sensor; they don't need to detect anything themselves.
	collision_layer = 1 << 3   # layer 4
	collision_mask = 0
	monitoring = false
	monitorable = true


func focus() -> void:
	if _focused or not enabled:
		return
	_focused = true
	EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	if not _focused:
		return
	_focused = false
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return _focused


## Called by the player when the interact action is pressed on this hotspot.
func interact() -> void:
	if not enabled:
		return
	used.emit()
	EventBus.emit_interactable_used(self)
