extends Control
## MemoryRoom — post-ending gallery of every memory the run reclaimed, with how
## it was resolved (Accepted/Denied) and totals. Encourages replay toward the
## secret ending. See docs/12_STORY_CONTENT_PLAN §4.

const MAIN_MENU: String = "res://scenes/main/MainMenu.tscn"

@onready var _list: VBoxContainer = $Center/Panel/VBox/Scroll/List
@onready var _count: Label = $Center/Panel/VBox/Count
@onready var _back: Button = $Center/Panel/VBox/Back


func _ready() -> void:
	_back.pressed.connect(func(): SceneRouter.change_scene(MAIN_MENU))
	_back.grab_focus()
	_populate()


func _populate() -> void:
	var total := MemoryDB.total_count()
	var found := GameState.collected_memories.size()
	_count.text = "%d / %d memories reclaimed" % [found, total]

	# List every known memory; grey out the ones not yet found (replay hook).
	for id in MemoryDB.all_ids():
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 8)
		if GameState.collected_memories.has(id):
			var accepted: bool = TruthManager.was_accepted(id)
			var badge := "[ACCEPTED]" if accepted else "[DENIED]"
			row.text = "%s  %s" % [MemoryDB.get_title(id), badge]
			row.add_theme_color_override(
				"font_color",
				Color(0.498039, 0.705882, 0.788235) if accepted else Color(0.721569, 0.4, 0.34)
			)
		else:
			row.text = "??? — (not yet remembered)"
			row.add_theme_color_override("font_color", Color(0.35, 0.36, 0.4))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(row)
