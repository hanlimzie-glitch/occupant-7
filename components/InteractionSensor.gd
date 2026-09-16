class_name InteractionSensor
extends Area2D
## Detects nearby interactables (InteractableComponent or HideSpot) and tracks the
## closest one. On interact, forwards to the focused target. Targets are
## duck-typed: they must expose `enabled`, `focus()`, `unfocus()`, `interact()`.
## See docs/10_TECH_ARCHITECTURE.md §4.

var _in_range: Array[Area2D] = []
var _current: Area2D = null


func _ready() -> void:
	# Detect the "interactable" layer (4). This sensor only monitors.
	collision_layer = 0
	collision_mask = 1 << 3
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _process(_delta: float) -> void:
	_update_focus()


func _on_area_entered(area: Area2D) -> void:
	if _is_interactable(area) and not _in_range.has(area):
		_in_range.append(area)


func _on_area_exited(area: Area2D) -> void:
	if _in_range.has(area):
		_in_range.erase(area)


## Focuses the closest enabled interactable; unfocuses the previous one.
func _update_focus() -> void:
	var nearest := _find_nearest()
	if nearest == _current:
		return
	if _current and is_instance_valid(_current):
		_current.unfocus()
	_current = nearest
	if _current:
		_current.focus()


func _find_nearest() -> Area2D:
	var best: Area2D = null
	var best_dist := INF
	for item in _in_range:
		if not is_instance_valid(item) or not _is_enabled(item):
			continue
		var d := global_position.distance_squared_to(item.global_position)
		if d < best_dist:
			best_dist = d
			best = item
	return best


## Called by the player when the interact input fires.
func try_interact() -> void:
	if _current and is_instance_valid(_current) and _is_enabled(_current):
		_current.interact()


func _is_interactable(area: Area2D) -> bool:
	# Duck-typed: anything exposing the interactable contract qualifies. This lets
	# new interactables (Door, ItemPickup, Bed, HideSpot, ...) work without editing
	# this list. See docs/10_TECH_ARCHITECTURE.md §4.
	return (
		area.has_method("focus")
		and area.has_method("unfocus")
		and area.has_method("interact")
		and "enabled" in area
	)


func _is_enabled(area: Area2D) -> bool:
	return "enabled" in area and area.enabled
