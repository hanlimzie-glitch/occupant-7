extends Node
## LucidityManager — the DREAD engine.
##
## Sole responsibility: own the Lucidity value, apply drain/regen from active
## "sources", compute the state band, and broadcast changes. It does NOT render
## anything — it only publishes a normalized distortion value; a LucidityOverlay
## node listens and drives the shader. See docs/05_GAMEPLAY_SYSTEMS.md §1.

enum LucidityState { CLEAR, UNEASE, DISTORTED, FALSE_REALITY }

signal state_changed(new_state: LucidityState)
## Normalized distortion 0.0 (clear) .. 1.0 (false reality), for the shader.
signal distortion_changed(amount: float)

const CONFIG_PATH: String = "res://data/config/lucidity_config.tres"

var config: LucidityConfig
var value: float = 80.0
var current_state: LucidityState = LucidityState.CLEAR

# Active environmental influences, toggled by world areas (M2 test uses inputs;
# real Smoke/Entity/Light hooks arrive in M3/M4).
var _sources: Dictionary = {
	"near_entity": false,
	"in_smoke": false,
	"in_light": false,
	"near_mia": false,
}

# Whether the meter is actively simulated (paused in menus, during flashbacks).
var active: bool = false


func _ready() -> void:
	config = load(CONFIG_PATH) as LucidityConfig
	if config == null:
		push_error("LucidityManager: missing config at %s" % CONFIG_PATH)
		config = LucidityConfig.new()
	reset()


## Restores Lucidity for a fresh run/level.
func reset() -> void:
	value = config.start_value
	for key in _sources:
		_sources[key] = false
	current_state = _compute_state(value)
	_broadcast()


func set_active(is_active: bool) -> void:
	active = is_active


## Called by world nodes to toggle an influence (e.g. entering Smoke).
func set_source(source: String, enabled: bool) -> void:
	if _sources.has(source):
		_sources[source] = enabled


## Instant hit (trauma) — clamps and rebroadcasts.
func apply_trauma() -> void:
	_add(-config.drain_on_trauma_event)


## Public instant change (positive = restore, negative = drain). For Setback etc.
func apply_delta(amount: float) -> void:
	_add(amount)


## Instant restore (accepting a memory).
func apply_accept_memory() -> void:
	_add(config.regen_on_accept_memory)


func _process(delta: float) -> void:
	if not active:
		return
	var net := _net_rate()   # per-second, positive = regen
	if net != 0.0:
		_add(net * delta)


## Net per-second change from all active sources. Computed once per frame to
## avoid drain/regen jitter (see edge case in systems doc).
func _net_rate() -> float:
	var rate := 0.0
	if _sources["near_entity"]:
		rate -= config.drain_per_sec_near_entity
	if _sources["in_smoke"]:
		rate -= config.drain_per_sec_in_smoke
	if _sources["in_light"]:
		rate += config.regen_per_sec_in_light
	if _sources["near_mia"]:
		rate += config.regen_per_sec_near_mia
	return rate


func _add(amount: float) -> void:
	var new_value: float = clampf(value + amount, 0.0, config.max_value)
	if is_equal_approx(new_value, value):
		return
	value = new_value
	_broadcast()


func _broadcast() -> void:
	var new_state := _compute_state(value)
	if new_state != current_state:
		current_state = new_state
		state_changed.emit(current_state)
	EventBus.lucidity_changed.emit(value)
	distortion_changed.emit(get_distortion())


func _compute_state(v: float) -> LucidityState:
	if v >= config.threshold_clear:
		return LucidityState.CLEAR
	elif v >= config.threshold_unease:
		return LucidityState.UNEASE
	elif v >= config.threshold_distorted:
		return LucidityState.DISTORTED
	return LucidityState.FALSE_REALITY


## Distortion is the inverse of lucidity, normalized 0..1 for the shader.
func get_distortion() -> float:
	return 1.0 - clampf(value / config.max_value, 0.0, 1.0)


func get_value() -> float:
	return value
