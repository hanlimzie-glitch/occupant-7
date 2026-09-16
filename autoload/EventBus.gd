extends Node
## EventBus — global signal hub.
##
## Sole responsibility: declare game-wide signals so systems can communicate
## without holding direct references to each other (decoupling).
## See docs/10_TECH_ARCHITECTURE.md §2.1.
##
## Rule: NO game logic lives here. Only signal declarations + tiny typed emit helpers.
##
## Signals here are emitted/consumed across other files by design, so the engine's
## "unused signal" check is silenced at file scope.
@warning_ignore_start("unused_signal")

# --- Player / interaction ---------------------------------------------------
signal interactable_focused(interactable: Node)   ## Player entered an interactable's range.
signal interactable_unfocused(interactable: Node) ## Player left range / focus changed.
signal interactable_used(interactable: Node)      ## Player pressed "interact" on the focused one.

# --- Scene flow -------------------------------------------------------------
signal scene_transition_started(target_path: String)
signal scene_transition_finished(target_path: String)

# --- Core systems (declared now, used from M2 onward) -----------------------
signal lucidity_changed(value: float)
signal truth_level_changed(value: int)
signal shift_started(state_id: String)
signal player_caught()

# --- Memory / Judgement (M5) ------------------------------------------------
signal memory_opened(fragment: Resource, trigger: Node)
signal memory_closed()

# --- Cheating / The Inspector (N2) ------------------------------------------
signal cheat_registered(total_cheats: int)

# --- Act 3 climax / endings (N3-N4) -----------------------------------------
signal final_choice_requested(door: Node)

# --- Objectives -------------------------------------------------------------
signal flag_changed(flag: String, value: bool)   ## Any GameState flag set/cleared.

# --- Environmental / puzzles (Act 1 full build) -----------------------------
signal note_requested(title: String, body: String)   ## Show a simple readable note.
signal codelock_requested(lock: Node)                 ## Open the code-entry UI.
signal clue_found(clue_id: String, value: String)     ## A code fragment/clue collected.

# --- Dialogue / NPCs (Act 1 rework) -----------------------------------------
## An NPC asked to speak. `npc` exposes lines + optional follow-up (memory/minigame).
signal dialogue_requested(npc: Node)
## Play a scripted conversation/cutscene: an array of line dicts
## ({speaker, text, side, portrait?, emotion?}). `on_done` optional Callable.
signal conversation_requested(lines: Array, on_done: Callable)
## A conversation/cutscene finished playing.
signal conversation_finished()
## Dialogue for `npc` finished playing all lines (UI closed).
signal dialogue_finished(npc: Node)

# --- Memory Cards minigame (given by an NPC) --------------------------------
## Request the card-matching minigame. On win: set `reward_flag` and open
## `reward_fragment` as a memory. `layout` is the fixed symbol arrangement.
signal cards_minigame_requested(config: Dictionary)
## Minigame closed. `won` = solved (rewards already applied by the UI).
signal cards_minigame_finished(won: bool)

# --- Animal Theme (v0.9.1 fix) ------------------------------------------------
signal animal_theme_changed(enabled: bool)
signal paw_print_found(position: Vector2)


## Convenience wrappers keep emit sites readable and type-checked in one place.
func emit_interactable_focused(interactable: Node) -> void:
	interactable_focused.emit(interactable)


func emit_interactable_unfocused(interactable: Node) -> void:
	interactable_unfocused.emit(interactable)


func emit_interactable_used(interactable: Node) -> void:
	interactable_used.emit(interactable)
