class_name MirrorAdam
extends CharacterBody2D
## Mirror-Adam — the "survivor-hero" Adam invented. Mirrors the player's movement
## with a delay, drifting through the mirror room. Not defeated by force — it is
## refused (the final choice). Touching it during Act 3 nudges the player back
## (a soft Setback), never a kill. See docs/04_CHARACTER_BIBLE.md §3.4.

## Seconds of delay before copying the player's position (the "lag" that makes it
## uncanny). Higher = easier to evade.
@export var delay: float = 0.7
@export var follow_speed: float = 60.0
@export var nudge_distance: float = 10.0

var _player: Node2D
var _history: Array[Vector2] = []
var _sample_accum: float = 0.0
const SAMPLE_STEP: float = 0.05  # record player pos every 50ms


func _ready() -> void:
	add_to_group("entity")
	var players := get_tree().get_nodes_in_group("player")
	_player = players[0] if not players.is_empty() else null


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	# Record the player's trail at a fixed rate.
	_sample_accum += delta
	if _sample_accum >= SAMPLE_STEP:
		_sample_accum = 0.0
		_history.append(_player.global_position)
		var max_samples := int(delay / SAMPLE_STEP)
		while _history.size() > max_samples:
			_history.pop_front()
	# Move toward the oldest recorded position (the delayed echo).
	if not _history.is_empty():
		var target: Vector2 = _history[0]
		global_position = global_position.move_toward(target, follow_speed * delta)
	# Soft nudge on contact (never a kill during the climax).
	if global_position.distance_to(_player.global_position) <= nudge_distance:
		EventBus.player_caught.emit()


## Shift/level hooks (so Level's group iteration doesn't error).
func set_aggression(_multiplier: float, _passive: bool) -> void:
	pass


func reset_for_shift() -> void:
	_history.clear()
