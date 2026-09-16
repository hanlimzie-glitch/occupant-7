extends Control
## BatteryIndicator — minimal battery gauge, bottom-right. Fades in only while the
## flashlight is on (diegetic, unobtrusive) per docs/07_UI_UX.md §2.
##
## Finds the Player's flashlight lazily so the HUD scene stays decoupled.

@onready var _fill: ColorRect = $Frame/Fill

var _flashlight: Flashlight


func _ready() -> void:
	modulate.a = 0.0
	call_deferred("_bind_flashlight")


func _bind_flashlight() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		# Fallback: search by type if the group wasn't set.
		var found := _find_player(get_tree().current_scene)
		if found:
			_flashlight = found.get_flashlight()
	else:
		_flashlight = (players[0] as Player).get_flashlight()

	if _flashlight:
		_flashlight.battery_changed.connect(_on_battery_changed)
		_flashlight.turned_on.connect(func(): _fade(1.0))
		_flashlight.turned_off.connect(func(): _fade(0.0))
		_on_battery_changed(_flashlight.get_battery_fraction())


func _on_battery_changed(fraction: float) -> void:
	# Bar width reflects charge; color warms toward red when low.
	_fill.anchor_right = fraction
	_fill.color = Color(0.5, 0.7, 0.79) if fraction > 0.2 else Color(0.72, 0.23, 0.12)


func _fade(target: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", target, 0.2)


func _find_player(node: Node) -> Player:
	if node is Player:
		return node
	for child in node.get_children():
		var r := _find_player(child)
		if r:
			return r
	return null
