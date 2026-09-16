class_name ReadableObject
extends Area2D
## ReadableObject — cheap environmental storytelling. Interacting shows a short
## note (title + body) via the NotePopup. Does NOT change Truth (that's for
## MemoryTrigger). Reusable across all acts. Duck-typed interactable.
## See docs/15_ACT1_FULL_BLUEPRINT.md §7.

@export var verb: String = "Read"
@export var enabled: bool = true
@export var title: String = "Note"
@export_multiline var body: String = ""
## Optional: only readable once (then verb greys out). Default re-readable.
@export var read_once: bool = false
## Optional: grant a clue (code fragment) when first read. Empty = none.
@export var grants_clue_id: String = ""
@export var grants_clue_value: String = ""

var _read: bool = false


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_readable")


func focus() -> void:
	if enabled and not (read_once and _read):
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled or (read_once and _read):
		return
	_read = true
	# Grant a clue on first read, if configured (e.g. a code fragment).
	if grants_clue_id != "" and not GameState.has_clue(grants_clue_id):
		GameState.set_clue(grants_clue_id, grants_clue_value)
		EventBus.clue_found.emit(grants_clue_id, grants_clue_value)
	EventBus.note_requested.emit(title, body)
	EventBus.emit_interactable_used(self)
