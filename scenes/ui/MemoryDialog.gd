extends Control
## MemoryDialog — presents a memory's flashback then an ACCEPT/DENY choice.
##
## Flow: show flashback text (Continue) -> show choice -> apply via TruthManager,
## restore Lucidity on ACCEPT -> close. Pauses the tree while open so the world
## freezes (diegetic "the moment stops"). See docs/07_UI_UX.md §4.5.
##
## UI note: at 320x180 the choice SENTENCES are shown as wrapped preview text; the
## buttons themselves stay short ("Accept"/"Deny") so nothing overflows.

@onready var _title: Label = $Panel/VBox/Title
@onready var _still: TextureRect = $Panel/VBox/Still
@onready var _body: Label = $Panel/VBox/Body
@onready var _accept_preview: Label = $Panel/VBox/AcceptPreview
@onready var _deny_preview: Label = $Panel/VBox/DenyPreview
@onready var _continue: Button = $Panel/VBox/Continue
@onready var _choices: HBoxContainer = $Panel/VBox/Choices
@onready var _accept: Button = $Panel/VBox/Choices/Accept
@onready var _deny: Button = $Panel/VBox/Choices/Deny

var _fragment: MemoryFragment
var _trigger: MemoryTrigger


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_continue.pressed.connect(_show_choice)
	_accept.pressed.connect(func(): _resolve(true))
	_deny.pressed.connect(func(): _resolve(false))
	# Highlight the matching preview line when a choice is focused.
	_accept.focus_entered.connect(func(): _emphasize(true))
	_deny.focus_entered.connect(func(): _emphasize(false))
	EventBus.memory_opened.connect(_on_memory_opened)
	FlashbackManager.flashback_finished.connect(_on_flashback_finished)


func _on_memory_opened(fragment: Resource, trigger: Node) -> void:
	_fragment = fragment as MemoryFragment
	_trigger = trigger as MemoryTrigger
	if _fragment == null:
		return
	# PLAYABLE: run the flashback scene first; the dialog opens afterwards.
	if _fragment.presentation == MemoryFragment.Presentation.PLAYABLE \
			and _fragment.flashback_scene != "":
		FlashbackManager.play(_fragment.id, _fragment.flashback_scene)
		return
	_present_dialog()


func _on_flashback_finished(memory_id: String) -> void:
	# Only react if it belongs to the memory we're currently resolving.
	if _fragment and _fragment.id == memory_id:
		_present_dialog()


func _present_dialog() -> void:
	_title.text = _fragment.title
	_body.text = _fragment.flashback_text
	_body.visible = true
	# STILL presentation: show the found-object image above the caption.
	if _fragment.presentation == MemoryFragment.Presentation.STILL and _fragment.still_image:
		_still.texture = _fragment.still_image
		_still.visible = true
	else:
		_still.texture = null
		_still.visible = false
	_continue.visible = true
	_choices.visible = false
	_accept_preview.visible = false
	_deny_preview.visible = false
	visible = true
	add_to_group("memory_open")
	get_tree().paused = true
	_continue.grab_focus()


func _show_choice() -> void:
	# Flashback collapses; the two possible responses show as wrapped previews.
	_body.visible = false
	_still.visible = false
	_accept_preview.text = "◈ %s" % _fragment.accept_text
	_deny_preview.text = "◇ %s" % _fragment.deny_text
	_accept_preview.visible = true
	_deny_preview.visible = true
	_continue.visible = false
	_choices.visible = true
	_accept.grab_focus()


func _emphasize(accept_focused: bool) -> void:
	_accept_preview.modulate.a = 1.0 if accept_focused else 0.5
	_deny_preview.modulate.a = 0.5 if accept_focused else 1.0


func _resolve(accepted: bool) -> void:
	var resolved := TruthManager.resolve_memory(_fragment.id, accepted, _fragment.truth_weight)
	if resolved:
		if accepted and _fragment.restores_lucidity_on_accept:
			LucidityManager.apply_accept_memory()
		if _trigger:
			_trigger.on_resolved()
	_close()


func _close() -> void:
	visible = false
	remove_from_group("memory_open")
	get_tree().paused = false
	EventBus.memory_closed.emit()
	_fragment = null
	_trigger = null
