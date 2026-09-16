extends Control
## NotePopup — simple reusable reader for ReadableObjects (notes, posters, labels).
## Pauses the tree while open; any interact/pause key closes it. Diegetic, minimal.
## See docs/07_UI_UX.md §2 and docs/15_ACT1_FULL_BLUEPRINT.md §7.

@onready var _title: Label = $Panel/VBox/Title
@onready var _body: Label = $Panel/VBox/Body

var _open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	EventBus.note_requested.connect(_on_note_requested)


func _on_note_requested(title: String, body: String) -> void:
	_title.text = title
	_body.text = body
	visible = true
	_open = true
	add_to_group("note_open")
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	_open = false
	visible = false
	remove_from_group("note_open")
	get_tree().paused = false
