extends Control
## CodeLockUI — keypad entry for CodeLock. Enter digits, submit (honest) or force
## (cheat). Pauses the tree while open. Reusable for every CodeLock.
## See docs/07_UI_UX.md and docs/06_QUEST_PUZZLE_DESIGN.md.

const MAX_LEN: int = 4

@onready var _display: Label = $Panel/VBox/Display
@onready var _hint: Label = $Panel/VBox/Hint
@onready var _pad: GridContainer = $Panel/VBox/Pad
@onready var _submit: Button = $Panel/VBox/Row/Submit
@onready var _force: Button = $Panel/VBox/Row/Force
@onready var _clear: Button = $Panel/VBox/Row/Clear
@onready var _close_btn: Button = $Panel/VBox/Row/Close

var _lock: CodeLock
var _entered: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	EventBus.codelock_requested.connect(_on_requested)
	# Wire digit buttons 0-9 (named "D0".."D9" in the pad).
	for i in range(10):
		var b: Button = _pad.get_node("D%d" % i)
		b.pressed.connect(_on_digit.bind(str(i)))
	_submit.pressed.connect(_on_submit)
	_force.pressed.connect(_on_force)
	_clear.pressed.connect(func(): _entered = ""; _refresh())
	_close_btn.pressed.connect(_close)


func _on_requested(lock: CodeLock) -> void:
	_lock = lock
	_entered = ""
	# If clue-based and fragments are missing, nudge the player to go find them.
	if not lock.code_from_clues.is_empty() and not lock.has_all_clues():
		_hint.text = lock.missing_clue_hint
	else:
		_hint.text = lock.hint
	_force.visible = lock.forceable
	visible = true
	add_to_group("codelock_open")
	get_tree().paused = true
	_refresh()
	_submit.grab_focus()


func _on_digit(d: String) -> void:
	if _entered.length() < MAX_LEN:
		_entered += d
		_refresh()


func _on_submit() -> void:
	if _lock and _lock.submit_code(_entered):
		_flash("UNLOCKED")
		await get_tree().create_timer(0.6).timeout
		_close()
	else:
		_flash("WRONG")
		_entered = ""
		_refresh()


func _on_force() -> void:
	if _lock:
		_lock.force_open()
		_flash("FORCED")
		await get_tree().create_timer(0.6).timeout
		_close()


func _refresh() -> void:
	var shown := _entered
	while shown.length() < MAX_LEN:
		shown += "_"
	_display.text = shown


func _flash(msg: String) -> void:
	_display.text = msg


func _close() -> void:
	visible = false
	remove_from_group("codelock_open")
	get_tree().paused = false
	_lock = null
