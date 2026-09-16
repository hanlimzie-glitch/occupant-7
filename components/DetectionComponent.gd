class_name DetectionComponent
extends Node2D
## DetectionComponent — an entity's senses (composition).
##
## Accumulates "awareness" of the player based on distance, the player's noise +
## light signature (from NoiseEmitter), and optional line-of-sight. Emits signals
## when the player is detected / lost so the entity FSM can react. Awareness is
## gradual (a fair "tell" window), never instant. See docs/05_GAMEPLAY_SYSTEMS.md §5.

signal player_detected(player: Node2D)
signal player_lost()

@export var data: EntityData

var awareness: float = 0.0
## Multiplier on awareness gain, set by The Shift via the entity (Truth-driven).
var aggression_multiplier: float = 1.0
## When passive, the entity never accrues awareness (Acceptance state).
var passive: bool = false

var _player: Node2D
var _noise: NoiseEmitter
var _detected: bool = false


func _ready() -> void:
	if data == null:
		push_warning("DetectionComponent: no EntityData assigned.")


func _physics_process(delta: float) -> void:
	if data == null:
		return
	if passive:
		# Acceptance: awareness bleeds away, player is effectively unnoticed.
		if awareness > 0.0:
			awareness = maxf(0.0, awareness - data.awareness_decay * delta)
			_evaluate()
		return
	_ensure_player()
	var perceivable := _perceived_amount()
	if perceivable > 0.0:
		awareness += perceivable * data.awareness_gain * aggression_multiplier * delta
	else:
		awareness -= data.awareness_decay * delta
	awareness = clampf(awareness, 0.0, data.detect_threshold * 1.5)
	_evaluate()


func get_last_known_position() -> Vector2:
	return _player.global_position if is_instance_valid(_player) else global_position


func set_passive(is_passive: bool) -> void:
	passive = is_passive


## Clears detection state (used on Shift so the chase starts fresh next time).
func reset_detection() -> void:
	awareness = 0.0
	_detected = false


## Returns detectability in [0..1] if the player is currently perceivable, else 0.
func _perceived_amount() -> float:
	if not is_instance_valid(_player) or _noise == null:
		return 0.0
	var dist := global_position.distance_to(_player.global_position)
	if dist > data.sense_radius:
		return 0.0
	# Player hiding is unperceivable (handled by hide state zeroing noise + a flag).
	if _player.has_method("is_hidden") and _player.is_hidden():
		return 0.0
	if data.needs_line_of_sight and not _has_line_of_sight():
		return 0.0
	var d := _noise.detectability(data.sound_weight, data.light_weight)
	# Closer = easier: scale by proximity (1 at entity, ~0 at sense edge).
	var proximity := 1.0 - (dist / data.sense_radius)
	return clampf(d * proximity, 0.0, 1.0)


func _evaluate() -> void:
	if not _detected and awareness >= data.detect_threshold:
		_detected = true
		player_detected.emit(_player)
	elif _detected and awareness <= data.detect_lose:
		_detected = false
		player_lost.emit()


func _has_line_of_sight() -> bool:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		global_position, _player.global_position, 1  # mask: world/wall layer (1)
	)
	query.collide_with_areas = false
	var hit := space.intersect_ray(query)
	return hit.is_empty()  # nothing between = clear sight


func _ensure_player() -> void:
	if is_instance_valid(_player):
		return
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0]
		_noise = _player.get_node_or_null("NoiseEmitter")
