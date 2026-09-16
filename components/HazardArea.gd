class_name HazardArea
extends Area2D
## HazardArea — an area that toggles a Lucidity source while the player is inside.
## Used for Smoke (drain) and, inverted, for Light/safe zones (regen).
## See docs/05_GAMEPLAY_SYSTEMS.md §1 & §6.

## Which LucidityManager source this area drives (e.g. "in_smoke", "in_light").
@export var source: String = "in_smoke"


func _ready() -> void:
	# Hazard lives on layer 6; detects the player (layer 2).
	collision_layer = 1 << 5
	collision_mask = 1 << 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is Player:
		LucidityManager.set_source(source, true)


func _on_body_exited(body: Node) -> void:
	if body is Player:
		LucidityManager.set_source(source, false)
