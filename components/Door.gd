class_name Door
extends Area2D
## Door — moves the player to a target marker (room-to-room within one scene).
## Duck-typed as an interactable. Can require a story flag (locked doors) and can
## emit on use. See docs/02_WORLD_BIBLE.md (motif "the door") & §3.

signal used_door()

@export var verb: String = "Open"
@export var enabled: bool = true
## NodePath to a Node2D marking where the player arrives.
@export var target_marker: NodePath
## If set, the door only opens when this GameState flag is true.
@export var required_flag: String = ""
## Message shown (via whisper) when locked.
@export var locked_message: String = "It won't open."


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_door")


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
	if required_flag != "" and not GameState.has_flag(required_flag):
		_whisper(locked_message)
		return
	var marker := _resolve_marker()
	if marker == null:
		push_warning("Door: target_marker not found.")
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player: Player = players[0]
	player.global_position = marker.global_position
	player.velocity = Vector2.ZERO
	used_door.emit()
	EventBus.emit_interactable_used(self)


func _resolve_marker() -> Node2D:
	if target_marker == NodePath(""):
		return null
	# Doors live nested inside room sub-nodes, so paths are resolved relative to
	# the SCENE ROOT (uniform regardless of which room the door sits in).
	var root := get_tree().current_scene
	if root:
		var n := root.get_node_or_null(target_marker)
		if n is Node2D:
			return n as Node2D
	# Fallback: relative to this door (supports self-contained test setups).
	var local := get_node_or_null(target_marker)
	return local as Node2D if local is Node2D else null


func _whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
	else:
		print("[Door] ", text)
