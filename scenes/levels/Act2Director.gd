extends Node
## Act2Director — orchestrates Act 2 beats ("The Neighbors"). Listens to events,
## gates progress on the four core memories, and drives the midpoint reveal +
## climax. See docs/12_STORY_CONTENT_PLAN §3 (Babak 2).
##
## Beats:
##   1. Intro whisper on arrival.
##   2. Reveal beat when `clipping` (news) resolved — "where am I, really?".
##   3. Climax when all 4 core (tape, report, panel, clipping) resolved -> Shift #2.

const CORE_MEMORIES: Array[String] = ["tape", "report", "panel", "clipping"]
const CLIMAX_FLAG: String = "act2_climax"

@export var intro_delay: float = 0.8
@export var intro_line: String = "The building has opened itself. More doors than there were. More rooms than there should be."

var _climax_done: bool = false


func _ready() -> void:
	EventBus.memory_closed.connect(_on_memory_closed)
	EventBus.cheat_registered.connect(_on_cheat)
	call_deferred("_intro")


func _intro() -> void:
	await get_tree().create_timer(intro_delay).timeout
	_whisper(intro_line)


func _on_cheat(_total: int) -> void:
	_whisper("A pen clicks somewhere behind you. Everything is in order, it says. It is lying.")


func _on_memory_closed() -> void:
	if TruthManager.is_resolved("clipping") and not GameState.has_flag("act2_reveal"):
		GameState.set_flag("act2_reveal")
		_whisper("This place burned three years ago. So where have you been walking? Whose footsteps are these?")
	# Progress feedback so the player knows how many core truths remain before the
	# night "lets them sleep" (fixes the confusing bed-does-nothing case).
	if not GameState.has_flag(CLIMAX_FLAG):
		var done := 0
		for id in CORE_MEMORIES:
			if TruthManager.is_resolved(id):
				done += 1
		if done > 0 and done < CORE_MEMORIES.size():
			_whisper("%d of %d truths reconstructed. The rest are still hidden in the building." % [done, CORE_MEMORIES.size()])
	_check_climax()


func _check_climax() -> void:
	if _climax_done or GameState.has_flag(CLIMAX_FLAG):
		return
	for id in CORE_MEMORIES:
		if not TruthManager.is_resolved(id):
			return
	_climax_done = true
	GameState.set_flag(CLIMAX_FLAG)
	_trigger_climax()


func _trigger_climax() -> void:
	await get_tree().create_timer(0.5).timeout
	if TruthManager.get_band() == TruthManager.Band.ACCEPTANCE:
		_whisper("You have reconstructed the night. It is unbearable. It is the truth.")
	else:
		_whisper("You keep the pieces from fitting. But the picture is already there, isn't it?")
	await get_tree().create_timer(3.5).timeout
	_whisper("Return to the bed and sleep. Let the fire finish remembering. — End of Act 2 —")


func _whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
	else:
		print("[Act2] ", text)
