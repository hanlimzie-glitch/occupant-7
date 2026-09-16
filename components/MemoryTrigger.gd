class_name MemoryTrigger
extends Area2D
## MemoryTrigger — an interactable object that, on use, opens a memory:
## flashback text -> ACCEPT/DENY choice -> consequences via TruthManager.
## Duck-typed as an interactable (verb/enabled/focus/unfocus/interact).
## See docs/05_GAMEPLAY_SYSTEMS.md §4.

signal opened(fragment: MemoryFragment)

@export var fragment: MemoryFragment
@export var verb: String = "Examine"
@export var enabled: bool = true
## If true, disappears once resolved (a memory can't be re-litigated).
@export var consume_on_resolve: bool = true


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_memory")
	# Already resolved (e.g. after load)? Hide it.
	if fragment and consume_on_resolve and TruthManager.is_resolved(fragment.id):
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
	opened.emit(fragment)
	EventBus.memory_opened.emit(fragment, self)


## Called by the memory UI once the player chooses.
func on_resolved() -> void:
	if consume_on_resolve:
		enabled = false
		visible = false
