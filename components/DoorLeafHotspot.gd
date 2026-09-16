extends Area2D
## DoorLeafHotspot — the interaction sensor target for a DoorLeaf. Duck-typed
## interactable that forwards focus/unfocus/interact to its DoorLeaf parent.
## `verb` & `enabled` are plain vars (kept in sync by the parent). See DoorLeaf.gd.

var enabled: bool = true
var verb: String = "Open"


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false


func focus() -> void:
	var p := get_parent()
	if p and not p._open and p.enabled:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	var p := get_parent()
	if p and p.has_method("interact"):
		p.interact()
