extends Node
## ObjectiveManager — the light-touch "what do I do?" layer (Hybrid design).
##
## Objectives are DATA (see `_defs` per act). Each has:
##   id, act, title, is_main (the primary goal), reveal_flag (flag that makes it
##   appear/whisper), done_flag (flag that marks it complete), hint (indirect).
##
## Design (per user decision "hybrid"):
##   * The MAIN objective for the act is discovered immediately and whispered.
##   * OPTIONAL objectives stay hidden until their `reveal_flag` is set (e.g. you
##     found the fuse box), then appear in the Journal + a soft whisper.
##   * Completion is DERIVED from GameState flags — no duplicate bookkeeping.
##
## Only responsibility: track/query objectives + broadcast changes. The Journal
## renders them; directors set the flags. See docs/07_UI_UX.md, docs/06.
## Autoload order: after GameState/TruthManager, before SceneRouter.

signal objective_revealed(id: String)
signal objective_completed(id: String)
signal objectives_changed()

# Per-act objective definitions. Kept declarative and easy to extend.
const DEFS: Array[Dictionary] = [
	# ---------------- ACT 1 ----------------
	{
		"id": "a1_main", "act": 1, "is_main": true,
		"title": "Find a way down and out of Marlowe Court.",
		"reveal_flag": "",                # revealed from the start
		"done_flag": "act1_climax",
		"hint": "The way out is below. But the building doesn't want you to leave.",
	},
	{
		"id": "a1_office", "act": 1, "is_main": false,
		"title": "Get into the manager's office.",
		"reveal_flag": "",                # known early (locked door teaches it)
		"done_flag": "safe_opened",
		"hint": "The office is locked. Managers keep their keys close — or hidden.",
	},
	{
		"id": "a1_power", "act": 1, "is_main": false,
		"title": "Restore power to the stairwell.",
		"reveal_flag": "found_fuse_box",  # appears once you find the dead panel
		"done_flag": "power_restored",
		"hint": "The stairwell is dead dark. Three fuses are missing from the box.",
	},
	{
		"id": "a1_tape", "act": 1, "is_main": false,
		"title": "Play the cassette you found.",
		"reveal_flag": "found_cassette",
		"done_flag": "tape",              # memory id doubles as done flag (resolved)
		"hint": "A tape needs a working player — and power. Find a battery.",
	},
	{
		"id": "a1_song", "act": 1, "is_main": false,
		"title": "Finish the little one's song.",
		"reveal_flag": "heard_song",
		"done_flag": "pz07_solved",
		"hint": "She hums the same tune. Something in the lobby remembers it too.",
	},
	{
		"id": "a1_ledger", "act": 1, "is_main": false,
		"title": "Open the locked records cabinet.",
		"reveal_flag": "found_records_cabinet",
		"done_flag": "pz08_solved",
		"hint": "Three numbers, hidden in three rooms. The building keeps its debts.",
	},
	{
		"id": "a1_memories", "act": 1, "is_main": false,
		"title": "Reconstruct the truth of the fire.",
		"reveal_flag": "",
		"done_flag": "act1_climax",
		"hint": "Every object here is a memory you'd rather not touch. Touch them anyway.",
	},
]


func _ready() -> void:
	# React to any flag change so objectives reveal/complete live.
	if EventBus.has_signal("flag_changed"):
		EventBus.flag_changed.connect(_on_flag_changed)


## Called by GameState.set_flag via EventBus (see wiring). Re-evaluates state.
func _on_flag_changed(flag: String, _value: bool) -> void:
	for d in _defs_for_act(GameState.current_act):
		if d["reveal_flag"] == flag and not is_seen(d["id"]):
			_reveal(d)
		if d["done_flag"] == flag:
			objective_completed.emit(d["id"])
			objectives_changed.emit()


## Reveal objectives that start visible for the current act (call on level ready).
## `announce_main` = whisper the main goal now (Act1Director suppresses it during
## its scripted cold-open, which already states the goal).
func init_for_act(act: int, announce_main: bool = true) -> void:
	for d in _defs_for_act(act):
		if d["reveal_flag"] == "" and not is_seen(d["id"]):
			_reveal(d, false)   # silent reveal for the always-on ones
	if announce_main:
		var main := get_main(act)
		if main and not is_completed(main):
			_whisper(get_title(main))
	objectives_changed.emit()


func _reveal(d: Dictionary, announce: bool = true) -> void:
	GameState.objectives_seen[d["id"]] = true
	objective_revealed.emit(d["id"])
	objectives_changed.emit()
	if announce:
		_whisper("New note: %s" % d["title"])


# --- Queries ----------------------------------------------------------------
func is_seen(id: String) -> bool:
	return GameState.objectives_seen.get(id, false)


func is_completed(id: String) -> bool:
	var d := _def(id)
	if d.is_empty():
		return false
	var f: String = d["done_flag"]
	# A memory id (tape) is "done" when resolved; otherwise it's a story flag.
	if TruthManager.is_resolved(f):
		return true
	return GameState.has_flag(f)


func get_title(id: String) -> String:
	var d := _def(id)
	return d.get("title", id)


func get_hint(id: String) -> String:
	var d := _def(id)
	return d.get("hint", "")


func get_main(act: int) -> String:
	for d in _defs_for_act(act):
		if d["is_main"]:
			return d["id"]
	return ""


## Ordered list of (id) the player has DISCOVERED for an act, main first.
func visible_objectives(act: int) -> Array[String]:
	var out: Array[String] = []
	for d in _defs_for_act(act):
		if is_seen(d["id"]):
			out.append(d["id"])
	out.sort_custom(func(a, b):
		return _def(a).get("is_main", false) and not _def(b).get("is_main", false))
	return out


# --- Internals --------------------------------------------------------------
func _defs_for_act(act: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in DEFS:
		if d["act"] == act:
			out.append(d)
	return out


func _def(id: String) -> Dictionary:
	for d in DEFS:
		if d["id"] == id:
			return d
	return {}


func _whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
