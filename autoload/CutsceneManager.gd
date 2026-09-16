extends Node
## CutsceneManager — plays scripted, once-only story scenes as VN conversations.
##
## A cutscene = an id + an Array of line dicts (see DialogueUI for the schema).
## `play(id)` runs it through EventBus.conversation_requested and marks it done in
## GameState (so it never replays). Directors call `play_if_new(id)`.
##
## Text-only for now (portraits are placeholder silhouettes); when the user adds
## splash art, drop a Texture2D into a line's "portrait" and it renders. Written
## to be emotional and character-driven per docs/03 & docs/04. See docs/19.
##
## Speakers (used for banner color + portrait side, resolved in DialogueUI):
##   "Adam" (you), "Mia" / "The Little One", "Devon" / "The Tenant", "" = narration.

signal cutscene_finished(id: String)

const L := "left"
const R := "right"
const C := "center"


func has_played(id: String) -> bool:
	return GameState.has_flag("cutscene_" + id)


## Play a cutscene once. Returns true if it started, false if already seen.
func play_if_new(id: String) -> bool:
	if has_played(id):
		return false
	return play(id)


func play(id: String) -> bool:
	var lines := _scene(id)
	if lines.is_empty():
		push_warning("CutsceneManager: unknown cutscene '%s'" % id)
		return false
	GameState.set_flag("cutscene_" + id)
	EventBus.conversation_requested.emit(lines, func(): _on_done(id))
	return true


func _on_done(id: String) -> void:
	cutscene_finished.emit(id)


# --- helpers to keep the script data readable --------------------------------
func _n(text: String) -> Dictionary:            # narration (no banner, centered)
	return {"speaker": "", "text": text, "side": C}

func _adam(text: String) -> Dictionary:         # Adam's internal voice (left)
	return {"speaker": "Adam", "text": text, "side": L}

func _mia(text: String) -> Dictionary:          # Mia (right)
	return {"speaker": "Mia", "text": text, "side": R}

func _devon(text: String) -> Dictionary:        # Devon / The Tenant (right)
	return {"speaker": "The Tenant", "text": text, "side": R}


func _scene(id: String) -> Array:
	match id:
		"a1_open":          return _a1_open()
		"a1_climax_accept": return _a1_climax(true)
		"a1_climax_deny":   return _a1_climax(false)
	return []


# ============================================================================
#  ACT 1 — COLD OPEN
# ============================================================================
func _a1_open() -> Array:
	return [
		_n("Black. The smell of smoke that never quite leaves."),
		_n("A voice — yours, but older, tired of itself:"),
		_adam("You weren't supposed to come back here."),
		_n("Light bleeds in. A small room. A single bed. A door you don't remember closing."),
		_adam("...Unit 7. When did I move in?"),
		_adam("No. I don't live here. I *manage* here. I managed here."),
		_n("The wallpaper is water-stained the shape of a hand. Somewhere below you, a clock ticks — and stops. 3:47."),
		_adam("Every clock in this building says 3:47. They can't all be broken."),
		_n("A child's crayon drawing is scratched into the wall by the bed. A house. A mother. A girl. A grey rabbit with one ear."),
		_adam("I need to get out. Down the stairs, out the front. That's all. That's simple."),
		_n("The building disagrees. But it lets you stand. It wants you to walk. It has been waiting."),
		_n("( Move — WASD.  Interact — E.  Find a way down, and out. )"),
	]


# ============================================================================
#  ACT 1 — CLIMAX (branches on Truth band)
# ============================================================================
func _a1_climax(accepted: bool) -> Array:
	var out: Array = []
	out.append(_n("The photograph. The report in your own hand. The pieces sit together now, and they make a shape you know."))
	if accepted:
		out.append(_adam("I knew them. I took the money. I let the sprinklers rot."))
		out.append(_adam("And when it burned — I had the keys. I had every key in the building."))
		out.append(_n("The walls seem to loosen, the way a held breath loosens just before you finally let it go."))
		out.append(_mia("You're doing the remembering. I can tell. Your face does the sad thing."))
		out.append(_mia("It's okay. I'm not scared of you. I just didn't want to be alone in the dark."))
	else:
		out.append(_adam("I panicked. Anyone would panic. It was smoke and screaming and I— I couldn't."))
		out.append(_n("But the walls lean closer, unconvinced. The building is patient. It has all the time you have left."))
		out.append(_mia("You're still hiding. Even now. Even from me."))
		out.append(_mia("That's okay. I'll wait. I'm good at waiting. Nobody ever found me in time."))
	out.append(_mia("You should sleep, mister. When you sleep, the house changes."))
	out.append(_mia("Maybe when you wake up, you'll remember my name."))
	out.append(_n("( Return to the bed in Unit 7 and sleep to continue. )   — End of Act 1 —"))
	return out
