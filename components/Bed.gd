class_name Bed
extends Area2D
## Bed — the save point + Shift trigger. Sleeping saves the run and reshapes the
## building (ShiftManager). Duck-typed as an interactable.
## See docs/05_GAMEPLAY_SYSTEMS.md §9 and docs/02_WORLD_BIBLE.md §2.

signal slept()

@export var verb: String = "Sleep"
@export var enabled: bool = true
@export var save_slot: int = 0
## If set AND this flag is true, sleeping advances to `next_scene` instead of an
## in-place Shift — used to progress between acts. Data-driven act progression.
@export var advance_flag: String = ""
@export_file("*.tscn") var next_scene: String = ""
## Whispered when the player tries to sleep-to-advance but the act isn't finished
## yet (avoids the confusing "nothing happened" silence).
@export var not_ready_message: String = "Not yet. The night isn't finished with you. Something here still needs to be faced."


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false
	AssetLibrary.skin(self, "prop_bed")


func focus() -> void:
	if enabled:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled:
		return
	slept.emit()
	EventBus.emit_interactable_used(self)
	_sleep()


func _sleep() -> void:
	# This bed is meant to advance an act. If the gating flag isn't met yet, tell
	# the player *why* instead of silently doing an in-place Shift (confusing).
	if advance_flag != "" and next_scene != "":
		if GameState.has_flag(advance_flag):
			GameState.current_act += 1
			GameState.save_to_slot(save_slot)
			print("[Sleep] Advancing to next act -> %s" % next_scene)
			_sleep_then_advance()
		else:
			_whisper(not_ready_message)
		return
	# Ordinary save bed: save (safe point), then Shift the building in place.
	GameState.save_to_slot(save_slot)
	print("[Sleep] Saved to slot %d." % save_slot)
	ShiftManager.perform_shift()


## Diegetic "close your eyes" beat before the act changes: a short whisper +
## pause so the transition reads as sleep, not an abrupt cut. SceneRouter then
## fades as usual.
func _sleep_then_advance() -> void:
	_whisper("You close your eyes. The house rearranges itself in the dark.")
	await get_tree().create_timer(1.6).timeout
	SceneRouter.change_scene(next_scene)


func _whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
	else:
		print("[Bed] ", text)
