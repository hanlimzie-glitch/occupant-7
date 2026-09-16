extends "res://scenes/flashback/FlashbackScene.gd"
## The Envelope flashback ("— Then —"): the night Adam forged the inspection
## report. A small sepia office; walk to the desk, sign once, it ends.
## Deliberately un-losable. See docs/13_SCRIPT_ACT1.md §4-5.
##
## Desk proximity is distance-based (not Area signals) for reliability.

const MOVE_SPEED: float = 50.0
const DESK_REACH: float = 22.0

@onready var _avatar: CharacterBody2D = $Avatar
@onready var _desk: Node2D = $Desk
@onready var _prompt: Label = $Prompt

var _beat: int = 0
var _can_sign: bool = false
var _ending: bool = false


func _ready() -> void:
	super._ready()
	_prompt.visible = false
	show_caption("— Then —")
	await get_tree().create_timer(1.2).timeout
	if not _ending:
		show_caption("The inspector is due at nine. The sprinklers have been dead for a year. Walk to the desk.")


func _physics_process(_delta: float) -> void:
	if _ending:
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_avatar.velocity = dir * MOVE_SPEED
	_avatar.move_and_slide()
	_check_desk()


func _check_desk() -> void:
	if _beat != 0:
		return
	if _avatar.global_position.distance_to(_desk.global_position) <= DESK_REACH:
		_beat = 1
		_can_sign = true
		show_caption("The report in one hand. A pen in the other.")
		_prompt.text = "[E] Sign"
		_prompt.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if _can_sign and not _ending and event.is_action_pressed("interact"):
		_sign()


func _sign() -> void:
	_ending = true
	_can_sign = false
	_prompt.visible = false
	show_caption("All it takes is a signature. Your signature.")
	await get_tree().create_timer(2.0).timeout
	show_caption("— Now —")
	await get_tree().create_timer(1.2).timeout
	end_flashback()
