extends Node
## Boot — first scene. Gives autoloads a frame to initialize, then routes to the
## main menu via SceneRouter. Keeps startup order explicit and testable.
## See docs/10_TECH_ARCHITECTURE.md §8.

const MAIN_MENU: String = "res://scenes/main/MainMenu.tscn"


func _ready() -> void:
	await get_tree().process_frame
	SceneRouter.change_scene(MAIN_MENU)
