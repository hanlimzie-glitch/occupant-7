extends Area2D
## ForceableLock — an obstacle with an HONEST path (a flag/condition) and a CHEAT
## path (force it). Forcing is fast but calls TruthManager.register_cheat() →
## erodes Truth + summons The Inspector. Embodies "the easy way is a lie".
## See docs/06_QUEST_PUZZLE_DESIGN.md §1 and docs/12_STORY_CONTENT_PLAN §4-5.

signal opened(honest: bool)

@export var verb_honest: String = "Unlock"
@export var verb_force: String = "Force it"
@export var enabled: bool = true
## Read by the interaction prompt; reflects honest vs force based on current state.
var verb: String:
	get:
		return verb_honest if _honest_available() else verb_force
## Flag that, when set, allows the honest unlock (e.g. found the code/key).
@export var honest_flag: String = ""
## Where the player arrives after it opens (optional door behaviour).
@export var target_marker: NodePath
## Truth penalty applied when forced.
@export var cheat_penalty: int = 12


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


## The prompt verb depends on whether the honest path is available yet.
func get_verb() -> String:
	return verb_honest if _honest_available() else verb_force


func interact() -> void:
	if not enabled:
		return
	var honest := _honest_available()
	if not honest:
		# Player chose the shortcut: cheat.
		TruthManager.register_cheat(cheat_penalty)
	_open(honest)


func _honest_available() -> bool:
	return honest_flag == "" or GameState.has_flag(honest_flag)


func _open(honest: bool) -> void:
	enabled = false
	opened.emit(honest)
	EventBus.emit_interactable_used(self)
	# If it doubles as a door, move the player.
	if target_marker != NodePath(""):
		var root := get_tree().current_scene
		var marker: Node = root.get_node_or_null(target_marker) if root else null
		var players := get_tree().get_nodes_in_group("player")
		if marker is Node2D and not players.is_empty():
			(players[0] as Node2D).global_position = (marker as Node2D).global_position
	visible = false
