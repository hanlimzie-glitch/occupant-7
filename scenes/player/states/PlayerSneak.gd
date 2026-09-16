extends State
## Player Sneak: slow, quiet movement (lower noise signature in later stealth work).
## Active while the sneak action is held. Returns to Walk/Idle otherwise.

var _player: Player


func enter() -> void:
	_player = host as Player


func physics_update(delta: float) -> String:
	var dir := _player.get_input_vector()
	if not Input.is_action_pressed("sneak"):
		return "Walk" if dir != Vector2.ZERO else "Idle"
	if dir == Vector2.ZERO:
		return "Idle"
	_player.apply_movement(dir, _player.sneak_speed, delta)
	return ""
