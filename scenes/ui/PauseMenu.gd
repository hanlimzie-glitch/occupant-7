extends Control
## PauseMenu — Esc during gameplay. Resume / Save / Return to Menu. Pauses the
## tree while open (diegetic freeze — the clock stays at 3:47). See docs/07_UI_UX.md §4.2.
##
## Coordinates with the Journal: it won't open while a memory dialog or journal is
## already up (checked via group membership).

const MAIN_MENU: String = "res://scenes/main/MainMenu.tscn"

@onready var _resume: Button = $Panel/VBox/Resume
@onready var _save: Button = $Panel/VBox/Save
@onready var _quit_menu: Button = $Panel/VBox/QuitToMenu
@onready var _status: Label = $Panel/VBox/Status

var _open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_resume.pressed.connect(close)
	_save.pressed.connect(_on_save)
	_quit_menu.pressed.connect(_on_quit_to_menu)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	# Don't fight other modal UI (journal / memory dialog).
	if not _open and _other_modal_open():
		return
	toggle()
	get_viewport().set_input_as_handled()


func toggle() -> void:
	if _open:
		close()
	else:
		_open_menu()


func _open_menu() -> void:
	_open = true
	visible = true
	_status.text = ""
	get_tree().paused = true
	_resume.grab_focus()


func close() -> void:
	_open = false
	visible = false
	get_tree().paused = false


func _on_save() -> void:
	var err := GameState.save_to_slot(0)
	_status.text = "Saved." if err == OK else "Save failed."


func _on_quit_to_menu() -> void:
	# Unpause before leaving so the next scene runs normally.
	get_tree().paused = false
	_open = false
	SceneRouter.change_scene(MAIN_MENU)


func _other_modal_open() -> bool:
	# Any modal UI marks itself with an "*_open" group while active.
	for g in ["journal_open", "memory_open", "note_open", "codelock_open"]:
		if not get_tree().get_nodes_in_group(g).is_empty():
			return true
	return false
