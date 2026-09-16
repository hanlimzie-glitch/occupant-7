extends "res://components/HazardArea.gd"
## Smoke — a living hazard volume that drains Lucidity while the player is inside
## (via HazardArea's "in_smoke" source) and visually creeps. Optionally clears
## when a linked condition is met (e.g. windows opened in PZ-07).
## See docs/04_CHARACTER_BIBLE.md §3.3 and docs/05_GAMEPLAY_SYSTEMS.md §1.

@export var drift_speed: float = 6.0
@export var cleared: bool = false

@onready var _visual: Polygon2D = get_node_or_null("Visual")

var _t: float = 0.0


func _ready() -> void:
	super._ready()          # HazardArea sets layer/mask + connects body signals
	source = "in_smoke"     # ensure this drives the smoke Lucidity source


func _process(delta: float) -> void:
	if cleared:
		return
	# Subtle breathing so the smoke feels alive (placeholder for shader/particles).
	_t += delta * drift_speed
	if _visual:
		_visual.modulate.a = 0.55 + 0.15 * sin(_t)


## Called by a puzzle (e.g. windows opened) to dissipate the smoke.
func clear_smoke() -> void:
	if cleared:
		return
	cleared = true
	LucidityManager.set_source(source, false)  # stop draining
	var tween := create_tween()
	if _visual:
		tween.tween_property(_visual, "modulate:a", 0.0, 1.5)
	tween.tween_callback(func(): monitoring = false)
