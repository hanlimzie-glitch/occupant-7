extends Node
## Act3Director — orchestrates the surreal climax ("The Fire"). Intro, tracks the
## two core memories, and unlocks the Final Door once the truth is assembled.
## The Final Door itself routes to the ending. See docs/12_STORY_CONTENT_PLAN §3.

const CORE_MEMORIES: Array[String] = ["the_choice", "the_door_unit7"]
const DOOR_FLAG: String = "final_door_unlocked"

@export var intro_delay: float = 0.8
@export var intro_line: String = "The building is burning now. It was always burning. The fire just had to catch up to you."
@export var final_door_path: NodePath

var _unlocked: bool = false


func _ready() -> void:
	EventBus.memory_closed.connect(_on_memory_closed)
	_lock_final_door()
	call_deferred("_intro")


func _intro() -> void:
	await get_tree().create_timer(intro_delay).timeout
	_whisper(intro_line)


func _lock_final_door() -> void:
	var door := get_node_or_null(final_door_path)
	if door and "enabled" in door:
		door.enabled = false  # sealed until the truth is assembled


func _on_memory_closed() -> void:
	if _unlocked:
		return
	for id in CORE_MEMORIES:
		if not TruthManager.is_resolved(id):
			return
	_unlocked = true
	GameState.set_flag(DOOR_FLAG)
	var door := get_node_or_null(final_door_path)
	if door and "enabled" in door:
		door.enabled = true
	_whisper("The way to Unit 7 is open. She is waiting behind the door. She has always been waiting.")


func _whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
	else:
		print("[Act3] ", text)
