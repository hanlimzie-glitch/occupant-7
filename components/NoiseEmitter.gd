class_name NoiseEmitter
extends Node
## NoiseEmitter — reports how "loud" and "visible" its owner currently is.
##
## Attached to the Player. Entities' DetectionComponent reads these values to
## decide whether they notice the player. Keeping sensing data on a component
## (composition) means any actor could emit noise later.
## See docs/05_GAMEPLAY_SYSTEMS.md §5.

## Noise level 0..1 (0 = silent, 1 = loud). Set by the player each frame.
var noise: float = 0.0
## Light signature 0..1 (0 = dark, 1 = flashlight on). Attracts light-seeking foes.
var light_signature: float = 0.0

# Reference presets so tuning lives in one place (still data-lite for M4).
const NOISE_IDLE: float = 0.0
const NOISE_SNEAK: float = 0.1
const NOISE_WALK: float = 0.45
const NOISE_HOLD_BREATH: float = 0.0


func set_from_state(state_name: String, flashlight_on: bool) -> void:
	match state_name:
		"Sneak":
			noise = NOISE_SNEAK
		"Walk":
			noise = NOISE_WALK
		"Hide", "HoldBreath":
			noise = NOISE_HOLD_BREATH
		_:
			noise = NOISE_IDLE
	light_signature = 1.0 if flashlight_on else 0.0


## Combined "detectability" a foe perceives, weighting sound vs light per foe.
func detectability(sound_weight: float, light_weight: float) -> float:
	return noise * sound_weight + light_signature * light_weight
