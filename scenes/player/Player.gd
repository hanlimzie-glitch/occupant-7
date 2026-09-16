class_name Player
extends CharacterBody2D
## Player controller (top-down). Movement lives in states; this node owns shared
## data (speed, facing), the flashlight, noise emission, and hide/breath API.
## See docs/01_GDD.md §7 and docs/10_TECH_ARCHITECTURE.md §6.1.

## Tunables. In later milestones these move into a balance resource (no magic
## numbers in code — Tech Architecture §10); kept as exports now for iteration.
@export var walk_speed: float = 55.0
@export var sneak_speed: float = 28.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0

## Last non-zero movement direction, used for facing (animations later).
var facing: Vector2 = Vector2.DOWN

var _hidden: bool = false
var _current_hidespot: HideSpot = null
var _pre_hide_position: Vector2 = Vector2.ZERO

@onready var _state_machine: StateMachine = $StateMachine
@onready var _sensor: InteractionSensor = $InteractionSensor
@onready var _flashlight: Flashlight = $Flashlight
@onready var _noise: NoiseEmitter = $NoiseEmitter
@onready var _animator: CharacterAnimator = $Animator

## True once an animated sprite sheet is driving the visuals.
var _animated: bool = false


func _ready() -> void:
	_state_machine.setup(self)
	_state_machine.state_changed.connect(_on_state_changed)
	# Art pipeline priority: (1) animated sheet, (2) static sprite, (3) polygon.
	_animated = _animator.setup()
	if _animated:
		for n in [$Outline, $BodyFill, $HeadFill]:
			n.visible = false
	else:
		# No sheet: try a single static PNG, else keep the polygon placeholder.
		AssetLibrary.apply_sprite(self, "char_adam",
			[$Outline, $BodyFill, $HeadFill], 20, 30.0)


func _unhandled_input(event: InputEvent) -> void:
	# Interact is handled in ONE place to avoid double-processing with the Hide
	# state (which previously also consumed it, causing an enter/exit race).
	if event.is_action_pressed("interact"):
		if _hidden:
			exit_hide()
		else:
			_sensor.try_interact()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("flashlight") and not _hidden:
		_flashlight.toggle()


func _on_state_changed(state_name: String) -> void:
	# Keep the noise signature in sync with what we're doing.
	_noise.set_from_state(state_name, _flashlight.is_on)


func _process(_delta: float) -> void:
	# Light signature can change without a state change (toggle while walking).
	if _state_machine.current_state:
		_noise.set_from_state(_state_machine.current_state.name, _flashlight.is_on)
	# Drive the animation from facing + whether we're actually moving.
	if _animated and not _hidden:
		_animator.update_from(facing, velocity.length() > 5.0)


## Exposes the flashlight so pickups/HUD can query battery.
func get_flashlight() -> Flashlight:
	return _flashlight


# --- Hiding -----------------------------------------------------------------
func is_hidden() -> bool:
	return _hidden


## Called by a HideSpot when the player chooses to hide.
func enter_hide(spot: HideSpot) -> void:
	_hidden = true
	_current_hidespot = spot
	_pre_hide_position = global_position  # remembered so we can step back out
	global_position = spot.get_hide_position()
	velocity = Vector2.ZERO
	if _flashlight.is_on:
		_flashlight.turn_off()  # can't shine a light while hidden
	if _animated:
		_animator.visible = false   # tuck the sprite away inside the hide spot
	_state_machine.transition_to("Hide")


## Leaves the hide spot, "stepping out" to a nearby spot rather than staying put.
## Priority: the spot's explicit exit position, else where we stood before hiding,
## else a safe fallback offset. Always checks the exit isn't inside a wall.
func exit_hide() -> void:
	var exit_pos := global_position
	if _current_hidespot:
		exit_pos = _current_hidespot.get_exit_position(_pre_hide_position)
		_current_hidespot.release()
		_current_hidespot = null
	global_position = _resolve_free_position(exit_pos, global_position)
	velocity = Vector2.ZERO
	_hidden = false
	if _animated:
		_animator.visible = true
	_state_machine.transition_to("Idle")


## Ensures a target position isn't blocked; falls back to `fallback` if it is.
func _resolve_free_position(target: Vector2, fallback: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	var params := PhysicsPointQueryParameters2D.new()
	params.position = target
	params.collision_mask = 1  # world/wall layer
	params.collide_with_bodies = true
	var hits := space.intersect_point(params, 1)
	return fallback if not hits.is_empty() else target


# --- Movement helpers (shared by states, no duplication) ---------------------
func get_input_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func apply_movement(direction: Vector2, speed: float, delta: float) -> void:
	if direction != Vector2.ZERO:
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
		facing = direction
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()


func stop(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
