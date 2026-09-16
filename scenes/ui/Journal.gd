extends Control
## Journal — toggled with J. Lists resolved memories (with ACCEPT/DENY status) and
## the current Truth Level band. Auto-fills from GameState/TruthManager. Pauses the
## world while open. See docs/07_UI_UX.md §4.3.

@onready var _list: VBoxContainer = $Panel/VBox/Scroll/List
@onready var _band_label: Label = $Panel/VBox/BandLabel

var _open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("journal"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("pause"):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_open = not _open
	visible = _open
	get_tree().paused = _open
	if _open:
		add_to_group("journal_open")
		_refresh()
	else:
		remove_from_group("journal_open")


func _refresh() -> void:
	for child in _list.get_children():
		child.queue_free()

	var total := MemoryDB.total_count()
	var found := GameState.collected_memories.size()
	_band_label.text = "State of mind: %s    (%d/%d memories)" % [
		_band_name(TruthManager.get_band()), found, total
	]

	# --- Objectives (Hybrid): main goal + discovered optional tasks ----------
	var objs := ObjectiveManager.visible_objectives(GameState.current_act)
	if not objs.is_empty():
		_add_header("OBJECTIVES")
		for oid in objs:
			var done := ObjectiveManager.is_completed(oid)
			var is_main: bool = ObjectiveManager._def(oid).get("is_main", false)
			var mark := "[x]" if done else "[ ]"
			var prefix := "> " if is_main else "  "
			var row := Label.new()
			row.text = "%s%s %s" % [prefix, mark, ObjectiveManager.get_title(oid)]
			row.add_theme_font_size_override("font_size", 8)
			var col: Color
			if done:
				col = Color(0.45, 0.55, 0.5)           # muted green-grey = done
			elif is_main:
				col = Color(0.86, 0.78, 0.55)           # amber = main goal
			else:
				col = Color(0.7, 0.72, 0.76)            # optional
			row.add_theme_color_override("font_color", col)
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_list.add_child(row)
			# Show the indirect hint for the FIRST incomplete objective only.
			if not done:
				var hint := ObjectiveManager.get_hint(oid)
				if hint != "":
					var h := Label.new()
					h.text = "     " + hint
					h.add_theme_font_size_override("font_size", 7)
					h.add_theme_color_override("font_color", Color(0.5, 0.52, 0.56))
					h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					_list.add_child(h)
		_add_header("MEMORIES")

	if GameState.collected_memories.is_empty():
		var empty := Label.new()
		empty.text = "No memories reclaimed yet."
		empty.add_theme_font_size_override("font_size", 7)
		empty.add_theme_color_override("font_color", Color(0.541176, 0.556863, 0.6))
		_list.add_child(empty)
		return

	for id in GameState.collected_memories:
		var accepted: bool = TruthManager.was_accepted(id)
		var badge := "[ACCEPTED]" if accepted else "[DENIED]"
		var row := Label.new()
		row.text = "%s  %s" % [MemoryDB.get_title(id), badge]
		row.add_theme_font_size_override("font_size", 8)
		# Accepted = cold blue; Denied = faded red (per UI/UX colour language).
		row.add_theme_color_override(
			"font_color",
			Color(0.498039, 0.705882, 0.788235) if accepted else Color(0.721569, 0.4, 0.34)
		)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(row)


func _add_header(text: String) -> void:
	var h := Label.new()
	h.text = text
	h.add_theme_font_size_override("font_size", 9)
	h.add_theme_color_override("font_color", Color(0.6, 0.62, 0.68))
	_list.add_child(h)


func _band_name(band: TruthManager.Band) -> String:
	match band:
		TruthManager.Band.DENIAL:
			return "Denial"
		TruthManager.Band.ACCEPTANCE:
			return "Acceptance"
		_:
			return "Uncertain"
