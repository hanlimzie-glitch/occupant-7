extends State
## Player Walk: normal-speed movement. Transitions to Sneak (hold) or Idle (no input).

var _player: Player


func enter() -> void:
	_player = host as Player


func physics_update(delta: float) -> String:
	var dir := _player.get_input_vector()
	if dir == Vector2.ZERO:
		return "Idle"
	if Input.is_action_pressed("sneak"):
		return "Sneak"
	_player.apply_movement(dir, _player.walk_speed, delta)
	return ""
