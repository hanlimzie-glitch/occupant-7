extends Control
## FinalChoice — the last decision UI at the door of Unit 7. Two choices under
## pressure: OPEN (face the truth) or TURN BACK (flee). Commits to the FinalDoor,
## then routes to the ending scene via EndingResolver. See docs/07_UI_UX.md §4.5.

const ENDING_SCENE: String = "res://scenes/main/Ending.tscn"

@onready var _open: Button = $Panel/VBox/Open
@onready var _turn: Button = $Panel/VBox/TurnBack
@onready var _line: Label = $Panel/VBox/Line

var _door: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_open.pressed.connect(func(): _commit("open"))
	_turn.pressed.connect(func(): _commit("turn_back"))
	EventBus.final_choice_requested.connect(_on_requested)


func _on_requested(door: Node) -> void:
	_door = door
	visible = true
	get_tree().paused = true
	_open.grab_focus()


func _commit(choice: String) -> void:
	if _door and _door.has_method("commit"):
		_door.commit(choice)
	visible = false
	get_tree().paused = false
	SceneRouter.change_scene(ENDING_SCENE)
