class_name FalseDoorPanel
extends Area2D
## FalseDoorPanel (part of PZ-02) — one door among several. Only the REAL one
## rewards; false ones either do nothing (honest inspection) or, if forced, make
## noise → attract entities / register a cheat. The real door has a diegetic tell
## (a sliver of light) readable when Lucidity is high enough.
## Theme: the easy way out is a lie. Duck-typed interactable.
## See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-02).

signal solved()

@export var verb: String = "Try the door"
@export var enabled: bool = true
@export var is_real: bool = false
## Lucidity at/above which the real door's "tell" (light under it) is visible.
@export var clarity_threshold: float = 55.0
## On solving the real door: grant this item flag (e.g. Office Key).
@export var reward_flag: String = "has_office_key"
@export var reward_message: String = "Behind the real door: the manager's keys."
## Forcing a FALSE door is noisy — registers a cheat (attracts the Inspector).
@export var cheat_penalty_on_false_force: int = 8

@onready var _tell: Node2D = get_node_or_null("Tell")

var _done: bool = false


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false
	if _tell:
		_tell.visible = false


func _process(_delta: float) -> void:
	# The real door's tell (light under it) only shows when the mind is clear.
	if _tell and is_real:
		_tell.visible = LucidityManager.get_value() >= clarity_threshold


func focus() -> void:
	if enabled and not _done:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled or _done:
		return
	if is_real:
		_done = true
		GameState.set_flag(reward_flag)
		EventBus.note_requested.emit("The Door", reward_message)
		solved.emit()
	else:
		# A false door. If the mind is clear, the player realizes it's painted;
		# if not, it tempts a forced entry (noisy → cheat).
		if LucidityManager.get_value() >= clarity_threshold:
			EventBus.note_requested.emit("The Door", "Painted on. Just a door drawn on the wall. Not this one.")
		else:
			TruthManager.register_cheat(cheat_penalty_on_false_force)
			EventBus.note_requested.emit("The Door", "You shove it. It doesn't open — it was never real. The noise echoes. Something heard you.")
	EventBus.emit_interactable_used(self)
