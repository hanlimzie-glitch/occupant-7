extends State
## Tenant Patrol: slow wander between patrol points (or drift around spawn).
## Transitions to Chase are driven by DetectionComponent via the Tenant script.

var _tenant: Tenant
var _index: int = 0
var _spawn: Vector2
var _wander_target: Vector2


func enter() -> void:
	_tenant = host as Tenant
	_spawn = _tenant.global_position
	_pick_next()


func physics_update(_delta: float) -> String:
	var speed: float = _tenant.data.patrol_speed if _tenant.data else 16.0
	_tenant.move_toward_point(_wander_target, speed)
	if _tenant.global_position.distance_to(_wander_target) < 4.0:
		_pick_next()
	return ""


func _pick_next() -> void:
	if _tenant.patrol_points.size() > 0:
		_index = (_index + 1) % _tenant.patrol_points.size()
		_wander_target = _tenant.patrol_points[_index]
	else:
		# Idle drift near spawn so it never feels frozen.
		var offset := Vector2(randf_range(-40, 40), randf_range(-40, 40))
		_wander_target = _spawn + offset
