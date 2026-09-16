extends Control
## CardsMinigame — a "memory" match-pairs minigame given by an NPC (Mia).
##
## A grid of face-down cards; flip two, keep them if the symbols match, else they
## flip back. Match every pair to win → sets a reward flag and opens a reward
## memory. Pauses the tree while open.
##
## DETERMINISTIC by design: the layout is a FIXED order (LAYOUTS[pairs]) so a
## written walkthrough is possible (see the puzzle guide doc). No RNG.
## See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-CARDS) and docs/04_CHARACTER_BIBLE.md.

# Fixed layouts: card index -> symbol id. Reading order left→right, top→bottom.
# 4 pairs = 8 cards in a 4x2 grid. Symbols are drawn as colored glyphs.
const LAYOUTS := {
	4: [0, 1, 2, 3, 1, 3, 0, 2],           # 4x2
	5: [0, 1, 2, 3, 4, 2, 0, 4, 1, 3],     # 5x2
	6: [0, 1, 2, 3, 4, 5, 3, 5, 1, 0, 4, 2] # 4x3
}
const COLS := {4: 4, 5: 5, 6: 4}

# Symbol palette (color + glyph). Themed to the child's world / the building.
# FIX v0.9.1: Animal theme paw glyph was emoji \uD83D\uDC3E which doesn't render in default font.
# Solution: support both glyph AND texture. If texture field exists, use icon instead of text.
const SYMBOLS := [
	{"glyph": "\u2665", "color": Color(0.82, 0.36, 0.40)},  # heart
	{"glyph": "\u2600", "color": Color(0.85, 0.72, 0.35)},  # sun
	{"glyph": "\u2302", "color": Color(0.55, 0.70, 0.82)},  # house
	{"glyph": "\u266A", "color": Color(0.60, 0.78, 0.55)},  # note
	{"glyph": "\u2726", "color": Color(0.78, 0.62, 0.85)},  # star
	{"glyph": "\u263E", "color": Color(0.70, 0.74, 0.80)},  # moon
]

# Animal theme symbols — FIX: paw now uses texture fallback, not emoji glyph
const ANIMAL_SYMBOLS := [
	{"glyph": "P", "texture": "prop_paw", "color": Color(0.45, 0.38, 0.34), "label": "paw"},  # FIX: was 🐾 emoji, now P + texture
	{"glyph": "\u2665", "color": Color(0.82, 0.36, 0.40), "label": "heart"},  # heart kept for Mia
	{"glyph": "\u273F", "color": Color(0.60, 0.78, 0.55), "label": "yarn"},   # flower/yarn
	{"glyph": "\u2605", "color": Color(0.85, 0.72, 0.35), "label": "fish"},   # star as fish
	{"glyph": "\u25CF", "color": Color(0.70, 0.74, 0.80), "label": "mouse"},  # circle as mouse
	{"glyph": "\u266A", "color": Color(0.55, 0.70, 0.82), "label": "bell"},   # note as bell
]

# Theme selection
var _current_theme_symbols: Array = []

@onready var _title: Label = $Panel/VBox/Title
@onready var _grid: GridContainer = $Panel/VBox/Grid
@onready var _status: Label = $Panel/VBox/Status

var _open: bool = false
var _config: Dictionary = {}
var _symbols: Array[int] = []       # card index -> symbol id
var _matched: Array[bool] = []      # card index -> matched?
var _buttons: Array[Button] = []
var _first: int = -1                # first flipped (waiting for second)
var _busy: bool = false             # ignore input during the mismatch flip-back
var _pairs_left: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	EventBus.cards_minigame_requested.connect(_on_requested)


func _on_requested(config: Dictionary) -> void:
	if _open:
		return
	_config = config
	var pairs: int = int(config.get("pairs", 4))
	if not LAYOUTS.has(pairs):
		pairs = 4
	_symbols.assign(LAYOUTS[pairs])
	_matched.clear()
	_buttons.clear()
	_first = -1
	_busy = false
	_pairs_left = pairs
	# FIX: Theme selection — animal theme if requested or flag enabled
	var theme: String = str(config.get("theme", "default"))
	if theme == "animal" or GameState.has_flag("animal_theme_enabled") or (has_node("/root/AnimalThemeManager") and get_node("/root/AnimalThemeManager").is_animal_theme_enabled()):
		_current_theme_symbols = ANIMAL_SYMBOLS
	else:
		_current_theme_symbols = SYMBOLS
	_title.text = "%s — %s" % [config.get("speaker", "?"), config.get("intro", "Match every pair.")]
	_build_grid(COLS.get(pairs, 4))
	_status.text = "Pairs left: %d" % _pairs_left
	_open = true
	visible = true
	add_to_group("cards_open")
	get_tree().paused = true


func _build_grid(cols: int) -> void:
	for c in _grid.get_children():
		c.queue_free()
	_grid.columns = cols
	for i in range(_symbols.size()):
		_matched.append(false)
		var b := Button.new()
		b.custom_minimum_size = Vector2(26, 26)
		b.focus_mode = Control.FOCUS_NONE
		b.text = ""
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_on_card_pressed.bind(i))
		_grid.add_child(b)
		_buttons.append(b)


func _on_card_pressed(idx: int) -> void:
	if _busy or _matched[idx] or idx == _first:
		return
	_show_face(idx, true)
	if _first == -1:
		_first = idx
		return
	# Second card chosen — evaluate.
	if _symbols[_first] == _symbols[idx]:
		_matched[_first] = true
		_matched[idx] = true
		_first = -1
		_pairs_left -= 1
		_status.text = "Pairs left: %d" % _pairs_left
		if _pairs_left <= 0:
			_win()
	else:
		# Mismatch: brief reveal, then flip both back.
		_busy = true
		var a := _first
		var b := idx
		_first = -1
		await get_tree().create_timer(0.7).timeout
		if is_instance_valid(self) and _open:
			_show_face(a, false)
			_show_face(b, false)
			_busy = false


func _show_face(idx: int, face_up: bool) -> void:
	var b := _buttons[idx]
	if face_up or _matched[idx]:
		# FIX: Use current theme symbols (animal or default)
		var palette: Array = _current_theme_symbols if _current_theme_symbols.size() > 0 else SYMBOLS
		var sym: Dictionary = palette[_symbols[idx] % palette.size()]
		# FIX: If symbol has texture (paw), use icon instead of emoji glyph that doesn't render
		if sym.has("texture"):
			var tex_key: String = str(sym["texture"])
			var tex := AssetLibrary.get_texture(tex_key)
			if tex != null:
				# Use icon — clear text and set icon
				b.text = ""
				b.icon = tex
				# FIX: Ensure icon is visible and properly sized (was invisible before)
				b.expand_icon = true
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				# Color modulate via theme
				b.add_theme_color_override("font_color", sym["color"])
				# For paw specifically, ensure no missing glyph box
				if sym.get("label", "") == "paw":
					b.add_theme_font_size_override("font_size", 18)
			else:
				# Fallback if texture missing: use glyph but with fixed font size
				b.icon = null
				b.text = sym.get("glyph", "?")
				b.add_theme_color_override("font_color", sym["color"])
				b.add_theme_font_size_override("font_size", 16)
		else:
			b.icon = null
			b.text = sym["glyph"]
			b.add_theme_color_override("font_color", sym["color"])
		b.disabled = _matched[idx]
	else:
		b.text = ""
		b.icon = null


func _win() -> void:
	_status.text = "All matched."
	# Apply rewards, then close.
	var reward_flag: String = _config.get("reward_flag", "")
	if reward_flag != "":
		GameState.set_flag(reward_flag)
	var frag = _config.get("reward_fragment", null)
	await get_tree().create_timer(0.6).timeout
	_close()
	if frag != null:
		EventBus.memory_opened.emit(frag, null)
	EventBus.cards_minigame_finished.emit(true)


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	# Allow bailing out with pause (no reward). Progress is not saved.
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
		EventBus.cards_minigame_finished.emit(false)


func _close() -> void:
	_open = false
	visible = false
	remove_from_group("cards_open")
	get_tree().paused = false
