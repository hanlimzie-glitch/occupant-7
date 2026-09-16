extends Control
## DialogueUI — visual-novel dialogue player (bottom bar + portrait slots).
##
## Presents a CONVERSATION: an ordered Array of line dicts. Each line dict:
##   {
##     "speaker": String,           # name shown in the banner ("" = pure narration)
##     "text":    String,           # the line body (typewriter revealed)
##     "side":    "left"|"right"|"center",  # which portrait slot lights up
##     "portrait": Texture2D|null,  # optional splash art (user adds later)
##     "color":   Color (optional), # banner tint per character
##   }
##
## Two entry points:
##   * EventBus.dialogue_requested(npc)  — legacy NPC path; we build a conversation
##     from the NPC's lines/speaker/side, then play it, then fire on_dialogue_done.
##   * EventBus.conversation_requested(lines, on_done) — scripted scenes/cutscenes.
##
## Pauses the tree (diegetic freeze). Advance/skip-typewriter with interact; the
## same key advances lines. Portraits are placeholders now (colored silhouettes)
## and swap to real splash art when a line provides `portrait`. See docs/07_UI_UX.md.

const TYPE_SPEED := 45.0   # characters per second

@onready var _banner: Panel = $Bar/Banner
@onready var _speaker: Label = $Bar/Banner/Speaker
@onready var _line: RichTextLabel = $Bar/Body/Line
@onready var _hint: Label = $Bar/Hint
@onready var _portrait_left: TextureRect = $PortraitLeft
@onready var _portrait_right: TextureRect = $PortraitRight
@onready var _silhouette_left: Polygon2D = $PortraitLeft/Silhouette
@onready var _silhouette_right: Polygon2D = $PortraitRight/Silhouette

var _open: bool = false
var _lines: Array = []
var _index: int = 0
var _npc: Node = null              # set only for the NPC path
var _on_done: Callable = Callable()
var _typing: bool = false
var _full_text: String = ""
var _char_progress: float = 0.0

const COL_MIA := Color(0.78, 0.66, 0.86)
const COL_ADAM := Color(0.72, 0.76, 0.82)
const COL_TENANT := Color(0.80, 0.45, 0.38)
const COL_NARR := Color(0.62, 0.64, 0.70)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	EventBus.dialogue_requested.connect(_on_dialogue_requested)
	EventBus.conversation_requested.connect(_on_conversation_requested)


# --- Entry: scripted conversation / cutscene --------------------------------
func _on_conversation_requested(lines: Array, on_done: Callable) -> void:
	if _open or lines.is_empty():
		return
	_npc = null
	_on_done = on_done
	_start(lines)


# --- Entry: legacy NPC (build a conversation from its fields) ----------------
func _on_dialogue_requested(npc: Node) -> void:
	if _open or npc == null:
		return
	_npc = npc
	_on_done = Callable()
	var raw: PackedStringArray = npc.get_current_lines() if npc.has_method("get_current_lines") else PackedStringArray()
	if raw.is_empty():
		raw = PackedStringArray(["..."])
	var speaker: String = npc.speaker if "speaker" in npc else "?"
	var side: String = npc.portrait_side if "portrait_side" in npc else "left"
	var col: Color = _color_for(speaker)
	var built: Array = []
	for l in raw:
		# Lines that start with a lowercase narrative cue (no quotes) render as
		# narration (centered, no banner); quoted lines keep the speaker.
		var is_quote := l.begins_with("\"") or l.begins_with("\u201c")
		built.append({
			"speaker": speaker if is_quote else "",
			"text": l,
			"side": side if is_quote else "center",
			"color": col,
		})
	_start(built)


func _start(lines: Array) -> void:
	_lines = lines
	_index = 0
	_open = true
	visible = true
	add_to_group("dialogue_open")
	get_tree().paused = true
	_render()


func _render() -> void:
	var d: Dictionary = _lines[_index]
	var speaker: String = d.get("speaker", "")
	var side: String = d.get("side", "left")
	var col: Color = d.get("color", _color_for(speaker))
	# Narration = no speaker OR explicitly centered: no banner, NO portrait at all.
	var is_narration := speaker == "" or side == "center"
	# Banner
	if is_narration:
		_banner.visible = false
	else:
		_banner.visible = true
		_speaker.text = speaker
		_speaker.add_theme_color_override("font_color", col)
	# Portraits: show ONLY the active speaker's side; hide the other and hide both
	# during narration (fixes stale portraits lingering from a previous line).
	_apply_portrait(_portrait_left, _silhouette_left,
		(not is_narration) and side == "left", d, col)
	_apply_portrait(_portrait_right, _silhouette_right,
		(not is_narration) and side == "right", d, col)
	# Typewriter
	_full_text = d.get("text", "")
	_line.text = _full_text
	_line.visible_ratio = 0.0
	_char_progress = 0.0
	_typing = true
	_update_hint()


func _apply_portrait(rect: TextureRect, sil: Polygon2D, active: bool, d: Dictionary, col: Color) -> void:
	# Inactive side: hide the slot entirely (hides the silhouette child too). This
	# clears any portrait left over from a previous line / previous speaker.
	if not active:
		rect.visible = false
		return
	rect.visible = true
	rect.modulate = Color(1, 1, 1, 1)
	var tex: Texture2D = d.get("portrait", null)
	if tex == null:
		tex = AssetLibrary.portrait_for(d.get("speaker", ""))
	if tex:
		rect.texture = tex
		sil.visible = false
	else:
		# Speaker has no portrait art yet -> show a neutral silhouette placeholder.
		rect.texture = null
		sil.visible = true
		sil.color = Color(col.r, col.g, col.b, 0.9)


func _process(delta: float) -> void:
	if not _open or not _typing:
		return
	_char_progress += TYPE_SPEED * delta
	var total := float(max(_full_text.length(), 1))
	_line.visible_ratio = clampf(_char_progress / total, 0.0, 1.0)
	if _line.visible_ratio >= 1.0:
		_typing = false
		_update_hint()


func _update_hint() -> void:
	var last := _index >= _lines.size() - 1
	if _typing:
		_hint.text = "[E] skip"
	else:
		_hint.text = "[E] close" if last else "[E] continue"


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _typing:
			# First press: finish the typewriter instantly.
			_typing = false
			_line.visible_ratio = 1.0
			_update_hint()
		else:
			_advance()


func _advance() -> void:
	if _index < _lines.size() - 1:
		_index += 1
		_render()
	else:
		_close()


func _close() -> void:
	_open = false
	visible = false
	remove_from_group("dialogue_open")
	get_tree().paused = false
	var npc := _npc
	var cb := _on_done
	_npc = null
	_on_done = Callable()
	_lines = []
	# Fire follow-ups AFTER unpausing so a memory/minigame can pause again cleanly.
	if npc and npc.has_method("on_dialogue_done"):
		npc.on_dialogue_done()
		EventBus.dialogue_finished.emit(npc)
	if cb.is_valid():
		cb.call()
	EventBus.conversation_finished.emit()


func _color_for(speaker: String) -> Color:
	var s := speaker.to_lower()
	if s.contains("little") or s.contains("mia"):
		return COL_MIA
	if s.contains("tenant") or s.contains("devon"):
		return COL_TENANT
	if s.contains("adam") or s == "you":
		return COL_ADAM
	return COL_NARR
