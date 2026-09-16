extends State
## Player Hide: concealed in a HideSpot. The player is unperceivable to entities
## (DetectionComponent checks is_hidden). Press interact to leave. While an entity
## is very close the player may hold breath (Ctrl) — releasing too late triggers a
## loud gasp. See docs/05_GAMEPLAY_SYSTEMS.md §5.

const BREATH_MAX: float = 5.0

var _player: Player
var _breath: float = BREATH_MAX
var _holding: bool = false


func enter() -> void:
	_player = host as Player
	_breath = BREATH_MAX
	_holding = false


# Note: leaving the hide spot is handled by Player._unhandled_input (single
# owner of the "interact" action) to avoid an enter/exit input race.


func physics_update(delta: float) -> String:
	_player.velocity = Vector2.ZERO
	# Hold-breath meter: drains while held, recovers while not.
	if Input.is_action_pressed("hold_breath"):
		_holding = true
		_breath = maxf(0.0, _breath - delta)
		if _breath <= 0.0:
			# Ran out of air: forced gasp — briefly noisy (a "tell" for entities).
			# In M4 this just resets the meter; gasp SFX + detectability spike land
			# with the audio pass.
			_gasp()
	else:
		if _holding:
			_holding = false
		_breath = minf(BREATH_MAX, _breath + delta * 0.5)
	return ""


func _gasp() -> void:
	# For M4 this simply resets the meter; a real gasp SFX + detectability spike
	# lands with the audio pass. Kept minimal & honest.
	_breath = BREATH_MAX * 0.5


func get_breath_fraction() -> float:
	return _breath / BREATH_MAX
