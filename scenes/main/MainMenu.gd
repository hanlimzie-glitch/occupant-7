extends Control
## Main menu. Minimal & diegetic per docs/07_UI_UX.md §4.1. New Game resets run
## data; Continue loads slot 0 and resumes the SAVED act; Memory Room appears once
## any ending has been reached.

const SAVE_SLOT: int = 0
const MEMORY_ROOM: String = "res://scenes/main/MemoryRoom.tscn"

## Which scene each act lives in (Continue routes to the saved act).
const ACT_SCENES := {
	1: "res://scenes/levels/Act1.tscn",
	2: "res://scenes/levels/Act2.tscn",
	3: "res://scenes/levels/Act3.tscn",
}

@onready var _continue: Button = $Center/Buttons/Continue
@onready var _new_game: Button = $Center/Buttons/NewGame
@onready var _memory_room: Button = $Center/Buttons/MemoryRoom
@onready var _quit: Button = $Center/Buttons/Quit


func _ready() -> void:
	_continue.pressed.connect(_on_continue)
	_new_game.pressed.connect(_on_new_game)
	_memory_room.pressed.connect(_on_memory_room)
	_quit.pressed.connect(_on_quit)

	var has_save := GameState.slot_exists(SAVE_SLOT)
	_continue.disabled = not has_save
	# Memory Room only after finishing at least once.
	_memory_room.visible = _has_completed_any()

	if has_save:
		_continue.grab_focus()
	else:
		_new_game.grab_focus()


func _on_continue() -> void:
	if GameState.load_from_slot(SAVE_SLOT):
		# Re-sync systems that derive from loaded data.
		TruthManager._ready()
		ShiftManager.perform_shift()  # rebuild building state from loaded truth
		var scene: String = ACT_SCENES.get(GameState.current_act, ACT_SCENES[1])
		SceneRouter.change_scene(scene)


func _on_new_game() -> void:
	GameState.reset()
	TruthManager._ready()
	SceneRouter.change_scene(ACT_SCENES[1])


func _on_memory_room() -> void:
	SceneRouter.change_scene(MEMORY_ROOM)


func _on_quit() -> void:
	get_tree().quit()


func _has_completed_any() -> bool:
	# Completion persists in the save file; peek it without altering current state.
	var data := GameState.peek_slot(SAVE_SLOT)
	var flags: Dictionary = data.get("story_flags", {})
	return (
		flags.get("completed_ashes", false)
		or flags.get("completed_smoke", false)
		or flags.get("completed_threshold", false)
	)
