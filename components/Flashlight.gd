class_name Flashlight
extends PointLight2D
## Flashlight — light as a resource (composition, attached to the Player).
##
## Toggling drains a shared battery. While ON it feeds LucidityManager's
## "in_light" source (regen). Battery low → the beam flickers as a warning.
## Later (M4) being lit also raises the player's visibility to The Tenant.
## See docs/05_GAMEPLAY_SYSTEMS.md §6.

signal battery_changed(fraction: float)
signal turned_on()
signal turned_off()

const CONFIG_PATH: String = "res://data/config/flashlight_config.tres"

var config: FlashlightConfig
var battery: float = 100.0
var is_on: bool = false

var _flicker_timer: float = 0.0


func _ready() -> void:
	config = load(CONFIG_PATH) as FlashlightConfig
	if config == null:
		push_error("Flashlight: missing config at %s" % CONFIG_PATH)
		config = FlashlightConfig.new()
	battery = config.start_battery
	enabled = false
	energy = 0.0
	texture_scale = config.light_range / 128.0  # texture is 256px (half = 128)
	battery_changed.emit(get_battery_fraction())


func _process(delta: float) -> void:
	if not is_on:
		return
	_drain(delta)
	_update_flicker(delta)


func toggle() -> void:
	if is_on:
		turn_off()
	elif battery > 0.0:
		turn_on()


func turn_on() -> void:
	if is_on or battery <= 0.0:
		return
	is_on = true
	enabled = true
	energy = config.light_energy
	LucidityManager.set_source("in_light", true)
	turned_on.emit()


func turn_off() -> void:
	if not is_on:
		return
	is_on = false
	enabled = false
	energy = 0.0
	LucidityManager.set_source("in_light", false)
	turned_off.emit()


## Adds battery (from a pickup), clamped. Does not auto-enable the light.
func add_battery(amount: float) -> void:
	battery = clampf(battery + amount, 0.0, config.max_battery)
	battery_changed.emit(get_battery_fraction())


func get_battery_fraction() -> float:
	return clampf(battery / config.max_battery, 0.0, 1.0)


func _drain(delta: float) -> void:
	battery = maxf(0.0, battery - config.drain_per_sec * delta)
	battery_changed.emit(get_battery_fraction())
	if battery <= 0.0:
		turn_off()  # Dead battery: light dies (safe fallbacks exist in level design).


func _update_flicker(delta: float) -> void:
	# Below the low threshold the beam sputters — a diegetic "get more batteries".
	if get_battery_fraction() > config.low_battery_fraction:
		energy = config.light_energy
		return
	_flicker_timer += delta
	var flicker := 0.6 + 0.4 * sin(_flicker_timer * 30.0) * randf()
	energy = config.light_energy * clampf(flicker, 0.25, 1.0)
