class_name DoorLeaf
extends StaticBody2D
## DoorLeaf — a PHYSICAL door for the unified world (Model B). Unlike the old
## teleport Door, this is a solid leaf that BLOCKS a corridor opening until its
## `required_flag` is satisfied, then swings "open" (collision + visual removed)
## so the player can walk through. Interacting while locked shows the message.
##
## Data-driven; placed by the unified generator across a corridor opening.
## Duck-typed interactable (verb/enabled/focus/unfocus/interact) so the player's
## sensor can prompt it. See docs/22_UNIFIED_WORLD_PLAN.md §2.2.

signal opened()

@export var verb: String = "Open"
@export var enabled: bool = true
## If set, the door stays solid until this GameState flag is true.
@export var required_flag: String = ""
@export_multiline var locked_message: String = "It won't open."
## Size of the leaf (matches the corridor opening width).
@export var leaf_size: Vector2 = Vector2(52, 8)
@export var leaf_color: Color = Color(0.35, 0.26, 0.18, 1.0)

var _open: bool = false
@onready var _shape: CollisionShape2D = $Shape
@onready var _vis: Polygon2D = $Vis
@onready var _hotspot: Area2D = $Hotspot


func _ready() -> void:
	collision_layer = 1   # world/wall layer while closed
	collision_mask = 0
	# Build/refresh visuals to match leaf_size.
	var rect := _shape.shape as RectangleShape2D
	if rect:
		rect.size = leaf_size
	var hw: float = leaf_size.x * 0.5
	var hh: float = leaf_size.y * 0.5
	_vis.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)])
	_vis.color = leaf_color
	# Hotspot lives on the interactable layer so the sensor can find it.
	_hotspot.collision_layer = 1 << 3
	_hotspot.collision_mask = 0
	_hotspot.monitorable = true
	_hotspot.monitoring = false
	_hotspot.verb = verb
	_hotspot.enabled = enabled
	# If the flag is already satisfied (e.g. loaded save), start open.
	if required_flag == "" or GameState.has_flag(required_flag):
		if required_flag != "":
			_do_open()
	# React to flags being set later (e.g. power_restored / key found).
	if required_flag != "":
		EventBus.flag_changed.connect(_on_flag_changed)


func _on_flag_changed(flag: String, value: bool) -> void:
	if not _open and flag == required_flag and value:
		_do_open()


# --- Interactable contract (called by DoorLeafHotspot child) -----------------
func interact() -> void:
	if _open:
		return
	if required_flag != "" and not GameState.has_flag(required_flag):
		_whisper(locked_message)
		return
	_do_open()


func _do_open() -> void:
	if _open:
		return
	_open = true
	enabled = false
	# Remove the block: disable collision + hide the leaf.
	_shape.set_deferred("disabled", true)
	_vis.visible = false
	opened.emit()


func _whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
	else:
		print("[DoorLeaf] ", text)
