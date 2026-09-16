extends State
## Player Idle: standing still. Decelerates to rest, watches for movement input.

var _player: Player


func enter() -> void:
	_player = host as Player


func physics_update(delta: float) -> String:
	_player.stop(delta)
	if _player.get_input_vector() != Vector2.ZERO:
		return "Sneak" if Input.is_action_pressed("sneak") else "Walk"
	return ""
