extends State
## Tenant Search: goes to the player's last known position, then *wanders* around
## it (rather than camping one spot) for `search_time`. If detection re-fires, the
## Tenant script sends us back to Chase. Times out -> Patrol, drifting away so it
## never feels like it's "guarding" a hiding spot. See docs/04_CHARACTER_BIBLE.md §3.1.

## How far around the last-known point it will roam while searching.
const WANDER_RADIUS: float = 42.0
## Time spent at each wander point before picking a new one.
const REPOINT_TIME: float = 1.1

var _tenant: Tenant
var _timer: float = 0.0
var _repoint: float = 0.0
var _reached: bool = false
var _target: Vector2


func enter() -> void:
	_tenant = host as Tenant
	_timer = 0.0
	_repoint = 0.0
	_reached = false
	_target = _tenant.last_known_position


func physics_update(delta: float) -> String:
	var speed: float = _tenant.data.patrol_speed if _tenant.data else 16.0

	if not _reached:
		_tenant.move_toward_point(_target, speed)
		if _tenant.global_position.distance_to(_target) < 6.0:
			_reached = true
			_pick_wander_point()
		return ""

	# Reached the area — actively look around instead of standing still.
	_timer += delta
	_repoint += delta
	_tenant.move_toward_point(_target, speed)
	if _repoint >= REPOINT_TIME or _tenant.global_position.distance_to(_target) < 6.0:
		_repoint = 0.0
		_pick_wander_point()

	var limit: float = _tenant.data.search_time if _tenant.data else 4.0
	if _timer >= limit:
		return "Patrol"
	return ""


func _pick_wander_point() -> void:
	var offset := Vector2(
		randf_range(-WANDER_RADIUS, WANDER_RADIUS),
		randf_range(-WANDER_RADIUS, WANDER_RADIUS)
	)
	_target = _tenant.last_known_position + offset
