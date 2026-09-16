extends Area2D
## ItemPickup — a named, one-shot interactable the player picks up with E.
## Emits through EventBus (via the shared interactable signal) so directors can
## react by node name. Disappears once taken. Duck-typed interactable.

@export var verb: String = "Take"
@export var enabled: bool = true
@export_multiline var take_message: String = ""
## Optional story flag set when picked up (e.g. "found_cassette").
@export var sets_flag: String = ""


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_item")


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
	enabled = false
	if sets_flag != "":
		GameState.set_flag(sets_flag)
	# Announce BEFORE freeing so listeners can read our name.
	EventBus.emit_interactable_used(self)
	if take_message != "":
		EventBus.note_requested.emit("Taken", take_message)
	# Unfocus so the prompt clears, then remove.
	EventBus.emit_interactable_unfocused(self)
	queue_free()
