class_name Tenant
extends CharacterBody2D
## The Tenant — the charred, slow, unkillable pursuer. Attracted to light & sound.
## Cannot be fought; only avoided, out-waited, or escaped (hide). Catching the
## player triggers a Setback (not death). Behaviour is data-driven via EntityData
## and split across FSM states. See docs/04_CHARACTER_BIBLE.md §3.1.

@export var data: EntityData
## Optional patrol points (global). Empty = idle-wander around spawn.
@export var patrol_points: Array[Vector2] = []
## Dormant entities start hidden & inactive until summoned (e.g. The Inspector,
## woken by the player cheating). See docs/04_CHARACTER_BIBLE.md §3.2.
@export var dormant: bool = false
## If true, this entity wakes when the player registers a cheat (Inspector).
@export var summoned_by_cheat: bool = false

var last_known_position: Vector2
var _spawn_position: Vector2
var _awake: bool = true
var _facing: Vector2 = Vector2.DOWN

@onready var _fsm: StateMachine = $StateMachine
@onready var _detection: DetectionComponent = $DetectionComponent
@onready var _animator: CharacterAnimator = get_node_or_null("Animator")


func _ready() -> void:
	_spawn_position = global_position
	if data:
		_detection.data = data
	_detection.player_detected.connect(_on_player_detected)
	_detection.player_lost.connect(_on_player_lost)
	_fsm.setup(self)
	# Art pipeline: if an animation sheet exists, use it & hide polygon placeholder.
	if _animator and _animator.setup():
		var body := get_node_or_null("Body")
		var ember := get_node_or_null("Ember")
		if body: body.visible = false
		if ember: ember.visible = false
	if summoned_by_cheat and EventBus.has_signal("cheat_registered"):
		EventBus.cheat_registered.connect(_on_cheat_registered)
	if dormant:
		_sleep()


func _sleep() -> void:
	_awake = false
	visible = false
	set_physics_process(false)
	_detection.set_passive(true)
	_detection.set_deferred("monitoring", false)


func wake() -> void:
	if _awake:
		return
	_awake = true
	visible = true
	set_physics_process(true)
	_detection.set_passive(false)
	_detection.reset_detection()


func _on_cheat_registered() -> void:
	# The Inspector answers dishonesty. Spawn near the player's last-known area.
	wake()


func _on_player_detected(player: Node2D) -> void:
	last_known_position = player.global_position
	_fsm.transition_to("Chase")


func _on_player_lost() -> void:
	# Head to where the player was last seen, then search.
	_fsm.transition_to("Search")


## Shared movement helper (states reuse it, no duplication).
func move_toward_point(point: Vector2, speed: float) -> void:
	var to := point - global_position
	if to.length() < 2.0:
		velocity = Vector2.ZERO
	else:
		velocity = to.normalized() * speed
		_facing = velocity
	move_and_slide()
	if _animator:
		_animator.update_from(_facing, velocity.length() > 5.0)


## Called by Chase state to keep tracking the visible player.
func get_detection() -> DetectionComponent:
	return _detection


## The catch: on contact with the player during chase, trigger a Setback.
func try_catch(player: Node2D) -> void:
	if player.has_method("is_hidden") and player.is_hidden():
		return
	EventBus.player_caught.emit()


## Applied by the Level on a Shift: Truth-driven aggression. Passive = the Tenant
## stops hunting (Acceptance) — "when you stop lying, they stop demanding."
func set_aggression(multiplier: float, passive: bool) -> void:
	_detection.aggression_multiplier = multiplier
	_detection.set_passive(passive)
	if passive:
		_fsm.transition_to("Patrol")


## Called on a Shift (sleep): the building rearranged, so the Tenant is placed
## back at its spawn and forgets the chase. Prevents it "camping" the sleeper.
func reset_for_shift() -> void:
	global_position = _spawn_position
	velocity = Vector2.ZERO
	last_known_position = _spawn_position
	_detection.awareness = 0.0
	_detection.reset_detection()
	_fsm.transition_to("Patrol")
