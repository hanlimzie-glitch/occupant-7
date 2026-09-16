class_name GatedMemory
extends Area2D
## GatedMemory (PZ-03 "The Tape") — a memory that can only be opened once a
## required item/flag is collected (e.g. you must find the cassette + battery for
## the tape player first). Until then, interacting explains what's missing.
## Duck-typed interactable. See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-03).

@export var fragment: MemoryFragment
@export var verb: String = "Play"
@export var enabled: bool = true
## Flags that must all be set before this memory can be opened.
@export var required_flags: Array[String] = []
@export_multiline var locked_message: String = "The tape player is dead. You need a working cassette and a battery."


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false
	if fragment and TruthManager.is_resolved(fragment.id):
		enabled = false
		visible = false


func focus() -> void:
	if enabled:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled or fragment == null:
		return
	if TruthManager.is_resolved(fragment.id):
		return
	# Check gating.
	for f in required_flags:
		if not GameState.has_flag(f):
			EventBus.note_requested.emit("The Tape", locked_message)
			return
	EventBus.memory_opened.emit(fragment, self)


func on_resolved() -> void:
	enabled = false
	visible = false
