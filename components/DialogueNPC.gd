class_name DialogueNPC
extends Area2D
## DialogueNPC — a character the player can TALK to.
##
## Duck-typed interactable (verb/enabled/focus/unfocus/interact). Interacting
## opens the DialogueUI, which plays `lines` one at a time. When the conversation
## finishes for the first time it performs an optional follow-up action:
##   * GRANT_MEMORY  — opens `grant_fragment` as a memory (ACCEPT/DENY).
##                     This is how a memory is obtained "from conversation".
##   * LAUNCH_CARDS  — starts the Memory-Cards minigame (config below); on win it
##                     grants `cards_reward_flag` and opens `cards_reward_fragment`.
## After the first pass it repeats `repeat_line` so the NPC stays talkable.
##
## Composition, one responsibility: it only knows WHAT to say/give; the UI knows
## HOW to present it. See docs/04_CHARACTER_BIBLE.md and docs/06_QUEST_PUZZLE_DESIGN.md.

const ACTION_NONE := "none"
const ACTION_GRANT_MEMORY := "grant_memory"
const ACTION_LAUNCH_CARDS := "launch_cards"

@export var speaker: String = "?"
@export var lines: PackedStringArray = PackedStringArray()
## Which portrait slot this speaker occupies in the VN bar ("left"/"right").
@export_enum("left", "right") var portrait_side: String = "left"
@export var verb: String = "Talk"
@export var enabled: bool = true
@export_multiline var repeat_line: String = "..."
## Optional flag set the first time this NPC finishes talking (e.g. reveal an
## objective they hint at). Empty = none.
@export var sets_flag_on_talk: String = ""

# --- Truth-band evolving dialogue --------------------------------------------
## When true, the character's REPEAT conversation (after their first scene /
## reward) is chosen by the player's Truth band: they "remember" Adam more as he
## accepts the truth. The FIRST conversation always uses `lines`. If the matching
## band array is empty, falls back to `repeat_line`.
## See docs/04_CHARACTER_BIBLE.md (Mia / Tenant arcs).
@export var use_truth_bands: bool = false
@export var lines_denial: PackedStringArray = PackedStringArray()
@export var lines_neutral: PackedStringArray = PackedStringArray()
@export var lines_acceptance: PackedStringArray = PackedStringArray()

# --- Follow-up action ---------------------------------------------------------
@export_enum("none", "grant_memory", "launch_cards") var after_action: String = ACTION_NONE
## For GRANT_MEMORY: the memory opened once the talk ends.
@export var grant_fragment: MemoryFragment
## For LAUNCH_CARDS: reward on winning the minigame.
@export var cards_reward_flag: String = ""
@export var cards_reward_fragment: MemoryFragment
## Number of matching pairs in the card game (difficulty).
@export var cards_pairs: int = 4
@export_multiline var cards_intro: String = "Match every pair to remember."

# --- Visual (placeholder + art pipeline) --------------------------------------
@export var body_color: Color = Color(0.55, 0.6, 0.68, 1.0)
## Full body height in px (Mia is short, a tenant is tall).
@export var body_height: float = 22.0
## AssetLibrary key for this character's in-world sprite (e.g. "char_mia"). If the
## file exists it replaces the polygon silhouette; otherwise the placeholder shows.
@export var art_key: String = ""
## AssetLibrary key for an ANIMATION sheet (e.g. "char_mia_sheet"). If present it
## takes priority over `art_key` (static) and the polygon placeholder. Uses the
## same 3x8 layout as the player (idle/walk x 4 dirs).
@export var anim_sheet_key: String = ""

var _done_once: bool = false


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false
	_build_visual()


## True once this NPC has delivered its reward (memory resolved / minigame won).
## Drives whether we show the main script or the repeat line, and prevents
## re-granting. Re-evaluated live so a bailed-out minigame stays re-attemptable.
func _reward_done() -> bool:
	if after_action == ACTION_GRANT_MEMORY and grant_fragment:
		return TruthManager.is_resolved(grant_fragment.id)
	if after_action == ACTION_LAUNCH_CARDS:
		if cards_reward_flag != "" and GameState.has_flag(cards_reward_flag):
			return true
		if cards_reward_fragment:
			return TruthManager.is_resolved(cards_reward_fragment.id)
	return _done_once


func _build_visual() -> void:
	var h := body_height
	# Interaction shape so the sensor can detect us (always present).
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, h + 12)
	shape.shape = rect
	shape.position = Vector2(0, -h * 0.5)
	add_child(shape)
	# Art pipeline priority: (1) animated sheet, (2) static sprite, (3) polygon.
	if anim_sheet_key != "" and AssetLibrary.get_texture(anim_sheet_key) != null:
		var anim := CharacterAnimator.new()
		anim.name = "Animator"
		anim.json_key = ""              # NPCs use grid sheets, not JSON
		anim.sheet_key = anim_sheet_key
		anim.layout = "rows"
		anim.frame_w = 192
		anim.frame_h = 384
		anim.idle_frames = 3
		anim.walk_frames = 3
		anim.display_height = h + 10
		anim.z_index = 20
		anim.position = Vector2(0, -h * 0.5)
		add_child(anim)
		anim.setup()
		return
	if art_key != "" and AssetLibrary.get_texture(art_key) != null:
		var s := AssetLibrary.apply_sprite(self, art_key, [], 20, h + 8)
		if s:
			s.position = Vector2(0, -h * 0.5)
		return
	# Placeholder silhouette (dark outline + lit fill, readable in dark or light).
	var outline := Polygon2D.new()
	outline.color = Color(0.05, 0.05, 0.07, 1.0)
	outline.polygon = PackedVector2Array([
		Vector2(-7, -h - 9), Vector2(7, -h - 9),
		Vector2(7, 3.0), Vector2(-7, 3.0),
	])
	add_child(outline)
	var body := Polygon2D.new()
	body.color = body_color
	body.polygon = PackedVector2Array([
		Vector2(-5, -h), Vector2(5, -h),
		Vector2(5, 1.0), Vector2(-5, 1.0),
	])
	add_child(body)
	var head := Polygon2D.new()
	head.color = body_color.lightened(0.25)
	head.polygon = PackedVector2Array([
		Vector2(-4, -h - 8), Vector2(4, -h - 8),
		Vector2(4, -h), Vector2(-4, -h),
	])
	add_child(head)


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
	EventBus.dialogue_requested.emit(self)


## Lines the UI should show right now. FIRST conversation = `lines`. Once the
## character's first scene/reward is done, the REPEAT conversation is chosen by
## the player's Truth band (if `use_truth_bands`) so the character evolves.
func get_current_lines() -> PackedStringArray:
	if not _reward_done():
		return lines
	if use_truth_bands:
		var banded := _band_lines()
		if not banded.is_empty():
			return banded
	return PackedStringArray([repeat_line])


func _band_lines() -> PackedStringArray:
	match TruthManager.get_band():
		TruthManager.Band.DENIAL:
			return lines_denial
		TruthManager.Band.ACCEPTANCE:
			return lines_acceptance
		_:
			return lines_neutral


## Called back by DialogueUI once the conversation is closed.
func on_dialogue_done() -> void:
	# Reveal-on-talk fires once regardless of reward state (e.g. hint objective).
	if sets_flag_on_talk != "" and not GameState.has_flag(sets_flag_on_talk):
		GameState.set_flag(sets_flag_on_talk)
	if _reward_done():
		return
	_done_once = true
	match after_action:
		ACTION_GRANT_MEMORY:
			_grant_memory()
		ACTION_LAUNCH_CARDS:
			_launch_cards()


func _grant_memory() -> void:
	if grant_fragment == null or TruthManager.is_resolved(grant_fragment.id):
		return
	# Open as a normal memory. We pass `null` as trigger (we manage our own state).
	EventBus.memory_opened.emit(grant_fragment, null)


func _launch_cards() -> void:
	EventBus.cards_minigame_requested.emit({
		"speaker": speaker,
		"pairs": cards_pairs,
		"intro": cards_intro,
		"reward_flag": cards_reward_flag,
		"reward_fragment": cards_reward_fragment,
	})
