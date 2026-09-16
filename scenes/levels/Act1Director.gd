extends Node
## Act1Director — orchestrates Act 1 story beats within the level (composition:
## a plain Node child of the level). Listens to game events and drives narrative
## gates without cluttering Level.gd. See docs/03_STORY_BIBLE.md §2 (Act 1) and
## docs/06_QUEST_PUZZLE_DESIGN.md.
##
## Beats:
##   1. Intro whisper on start ("you wake in Unit 7").
##   2. Find the manager's keys (a pickup sets flag) -> office door unlocks.
##   3. Resolve both core memories (photograph, envelope) -> Act 1 climax.

const CORE_MEMORIES: Array[String] = ["photograph", "envelope"]
const KEY_FLAG: String = "has_office_key"
const CLIMAX_FLAG: String = "act1_climax"

@export var intro_delay: float = 0.6

var _climax_done: bool = false


func _ready() -> void:
	EventBus.memory_closed.connect(_on_memory_closed)
	EventBus.interactable_used.connect(_on_interactable_used)
	# Set up the Hybrid objective layer for Act 1. Suppress its main-goal whisper
	# on a fresh run: the opening cutscene below states the goal. On a loaded save
	# the cutscene is skipped, so announce it there instead.
	var fresh := not CutsceneManager.has_played("a1_open")
	ObjectiveManager.init_for_act(1, not fresh)
	call_deferred("_intro")


func _intro() -> void:
	# Play the cinematic cold-open once (skipped on load / Setback respawn).
	await get_tree().create_timer(intro_delay).timeout
	CutsceneManager.play_if_new("a1_open")


func _on_interactable_used(interactable: Node) -> void:
	# The key pickup names itself "OfficeKey"; picking it up unlocks the office.
	if interactable and interactable.name == "OfficeKey":
		GameState.set_flag(KEY_FLAG)
		_whisper("Manager's keys. Why do I have keys to every unit?")


func _on_memory_closed() -> void:
	# Teach the pattern early: report how many core truths remain this act.
	if not GameState.has_flag(CLIMAX_FLAG):
		var done := 0
		for id in CORE_MEMORIES:
			if TruthManager.is_resolved(id):
				done += 1
		if done > 0 and done < CORE_MEMORIES.size():
			_whisper("%d of %d truths reconstructed. Find the rest before you rest." % [done, CORE_MEMORIES.size()])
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
	# Act 1 climax: the truth of the fire surfaces. A full VN cutscene that
	# branches on the player's Truth band, then the nudge to sleep (which triggers
	# Shift #1 -> Act 2 when the player returns to bed).
	await get_tree().create_timer(0.6).timeout
	if TruthManager.get_band() == TruthManager.Band.ACCEPTANCE:
		CutsceneManager.play("a1_climax_accept")
	else:
		CutsceneManager.play("a1_climax_deny")


func _whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
	else:
		print("[Act1] ", text)
