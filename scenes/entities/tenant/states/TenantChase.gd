extends State
## Tenant Chase: relentlessly moves toward the player's last known position while
## still perceivable. On contact -> Setback (via Tenant.try_catch). When the player
## is lost, the Tenant script switches us to Search. Slow but tireless.

const CATCH_DISTANCE: float = 10.0

var _tenant: Tenant
var _player: Node2D


func enter() -> void:
	_tenant = host as Tenant
	var players := _tenant.get_tree().get_nodes_in_group("player")
	_player = players[0] if not players.is_empty() else null


func physics_update(_delta: float) -> String:
	if not is_instance_valid(_player):
		return "Patrol"
	# Track live position while we can perceive; DetectionComponent handles loss.
	_tenant.last_known_position = _player.global_position
	var speed: float = _tenant.data.chase_speed if _tenant.data else 30.0
	_tenant.move_toward_point(_player.global_position, speed)
	if _tenant.global_position.distance_to(_player.global_position) <= CATCH_DISTANCE:
		_tenant.try_catch(_player)
	return ""
