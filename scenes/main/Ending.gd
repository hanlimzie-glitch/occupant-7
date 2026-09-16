extends Control
## Ending — resolves and presents one of the three endings with an epilogue, and
## (for the true/secret endings) an in-memoriam for the victims. Offers the Memory
## Room and a return to the menu. See docs/12_STORY_CONTENT_PLAN §4.

const MAIN_MENU: String = "res://scenes/main/MainMenu.tscn"
const MEMORY_ROOM: String = "res://scenes/main/MemoryRoom.tscn"

@onready var _title: Label = $Center/VBox/Title
@onready var _body: Label = $Center/VBox/Body
@onready var _memoriam: Label = $Center/VBox/Memoriam
@onready var _memories_btn: Button = $Center/VBox/Buttons/Memories
@onready var _menu_btn: Button = $Center/VBox/Buttons/ToMenu

# Victims — named honestly (the heart of the true/secret endings). Tersirat,
# terhormat; the impact is the naming, not spectacle. See Story Bible §7.
const IN_MEMORIAM := "In memoriam\n\nRosa Nunez\nMia Nunez, age 6\n— and the others the building remembers —"

const TEXT := {
	"ashes": {
		"title": "ASHES",
		"body": "You opened the door. You carried her out of the fire the only way left to you — by finally admitting you could have, and didn't. The building lets go. So, at last, do you.",
		"show_memoriam": true,
	},
	"smoke": {
		"title": "SMOKE",
		"body": "You turned away. You always turn away. The smoke takes your face, your name, your excuses — and gives you a door of your own to guard. Someone new will wake in Unit 7 soon.",
		"show_memoriam": false,
	},
	"threshold": {
		"title": "THRESHOLD",
		"body": "You found every piece and refused every easy lie. She opens the door for you. Not forgiveness — she cannot give that. But she lets you see them true, and say their names. You carry that out with you.",
		"show_memoriam": true,
	},
}


func _ready() -> void:
	var ending := EndingResolver.resolve()
	var id := EndingResolver.ending_id(ending)
	var data: Dictionary = TEXT.get(id, TEXT["smoke"])
	_title.text = data["title"]
	_body.text = data["body"]
	_memoriam.text = IN_MEMORIAM if data["show_memoriam"] else ""
	_memoriam.visible = data["show_memoriam"]
	_memories_btn.pressed.connect(_on_memories)
	_menu_btn.pressed.connect(_on_menu)
	_menu_btn.grab_focus()
	# Mark completion & persist it so the menu's Memory Room unlock survives.
	GameState.set_flag("completed_%s" % id)
	GameState.save_to_slot(0)


func _on_memories() -> void:
	SceneRouter.change_scene(MEMORY_ROOM)


func _on_menu() -> void:
	SceneRouter.change_scene(MAIN_MENU)
