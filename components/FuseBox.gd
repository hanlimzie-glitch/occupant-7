class_name FuseBox
extends Area2D
## FuseBox (PZ-06 "The Dark Wing") — a REQUIRED gate. The stairwell is dead until
## the player finds all `required_fuses` fuses (ItemPickups that set flags) and
## installs them here. Interacting installs as many fuses as you're carrying and
## reports progress; when all are in, sets `done_flag` (power restored) which
## unlocks the stairwell door.
##
## Duck-typed interactable. Data-driven: fuse flags + done flag are exported.
## See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-06) and ObjectiveManager (a1_power).

signal solved()

@export var verb: String = "The fuse box"
@export var enabled: bool = true
## Flags that represent "I am carrying fuse N" (set by fuse pickups).
@export var required_fuses: Array[String] = ["fuse_1", "fuse_2", "fuse_3"]
## Flag set when this puzzle first becomes known (reveals the a1_power objective).
@export var reveal_flag: String = "found_fuse_box"
## Flag set once all fuses are installed.
@export var done_flag: String = "power_restored"
@export_multiline var solve_message: String = "The last fuse bites home. Somewhere below, a transformer hums awake and the stairwell lights stutter on. The way down is open."

var _solved: bool = false


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_fusebox")
	if GameState.has_flag(done_flag):
		_solved = true


func focus() -> void:
	if enabled:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled or _solved:
		return
	# First look reveals the objective.
	if reveal_flag != "" and not GameState.has_flag(reveal_flag):
		GameState.set_flag(reveal_flag)
	var have := 0
	var installed := 0
	for f in required_fuses:
		if GameState.has_flag(f):
			have += 1
		if GameState.has_flag(f + "_installed"):
			installed += 1
	# Install any carried-but-not-installed fuses now.
	for f in required_fuses:
		if GameState.has_flag(f) and not GameState.has_flag(f + "_installed"):
			GameState.set_flag(f + "_installed")
			installed += 1
	if installed >= required_fuses.size():
		_win()
	else:
		EventBus.note_requested.emit(
			"The Fuse Box",
			"Power panel. %d of %d fuses are seated. The empty slots stare back at you.\nFuses are scattered where the building broke — look in the far rooms." % [
				installed, required_fuses.size()]
		)


func _win() -> void:
	_solved = true
	enabled = false
	GameState.set_flag(done_flag)
	solved.emit()
	EventBus.note_requested.emit("The Fuse Box — POWER RESTORED", solve_message)
