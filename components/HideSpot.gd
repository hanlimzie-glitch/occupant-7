class_name HideSpot
extends Area2D
## HideSpot — a place the player can hide (wardrobe, under-bed). Capacity 1.
##
## Exposes itself to the player's InteractionSensor as an InteractableComponent-like
## focus target. When used, it tells the player to enter the Hide state and snaps
## them to the spot. See docs/05_GAMEPLAY_SYSTEMS.md §5.

signal entered()
signal exited()

## Verb shown by the interaction prompt.
@export var verb: String = "Hide"
@export var enabled: bool = true
## Optional local offset where the player steps out. If zero, the player returns
## to where they stood before hiding (a natural "step back out").
@export var exit_offset: Vector2 = Vector2.ZERO

var _occupied: bool = false


func _ready() -> void:
	# Reuse the interactable layer (4) so the player's sensor can focus it.
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_hidespot")


# --- Interactable-like API (duck-typed by InteractionSensor) -----------------
func focus() -> void:
	if enabled and not _occupied:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false  # HideSpot doesn't track focus itself; sensor manages it.


func interact() -> void:
	if not enabled or _occupied:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player: Player = players[0]
	if player.is_hidden():
		return
	_occupied = true
	player.enter_hide(self)
	entered.emit()
	EventBus.emit_interactable_used(self)


## Called by the player when leaving the hide spot.
func release() -> void:
	_occupied = false
	exited.emit()


func get_hide_position() -> Vector2:
	return global_position


## Where the player should appear when leaving. Uses the configured offset if set,
## otherwise the position they occupied before hiding.
func get_exit_position(pre_hide_position: Vector2) -> Vector2:
	if exit_offset != Vector2.ZERO:
		return global_position + exit_offset
	return pre_hide_position
