class_name ChairPuzzle
extends Node2D
## ChairPuzzle (PZ-01, reworked) — "find the chair that rocks by itself".
##
## A room holds several chairs. Most are still; ONE rocks gently on its own (a
## subtle looping tween). The player inspects chairs: the wrong ones give a
## creeping flavour line; inspecting the rocking chair SOLVES the puzzle →
## sets `solve_flag` and grants `reward_flag` (the office key), then opens a
## memory/whisper. Deterministic: `rocking_index` is fixed, so a guide exists.
##
## Self-contained: spawns its own chair children, each a duck-typed interactable
## that forwards to this parent. No timers gate the solve (avoids the old
## SequencePuzzle bug where note_requested paused the flashing sequence).
## See docs/06_QUEST_PUZZLE_DESIGN.md (PZ-01).

signal solved()

@export var enabled: bool = true
## Number of chairs to spawn.
@export var chair_count: int = 5
## Which chair (0-based, in spawn order) is the rocking one. Fixed → guidable.
@export var rocking_index: int = 2
## Local offsets for each chair, relative to this node (index-aligned).
@export var chair_offsets: Array[Vector2] = [
	Vector2(-70, -30), Vector2(0, -40), Vector2(70, -25),
	Vector2(-40, 40), Vector2(50, 45),
]
@export var solve_flag: String = "pz01_solved"
@export var reward_flag: String = "has_office_key"
@export_multiline var solve_message: String = "You steady the rocking chair. Behind the loose seat cushion: the manager's keyring. Keys to every unit."
## Flavour lines shown when inspecting a still chair (cycled).
@export var wrong_lines: PackedStringArray = PackedStringArray([
	"An ordinary chair. Cold to the touch.",
	"Just a chair. Dust on the seat, undisturbed.",
	"Nothing. But you feel watched turning your back on it.",
	"Someone sat here often — the cushion is worn thin.",
])

var _solved: bool = false
var _chairs: Array[Node2D] = []
var _wrong_i: int = 0


func _ready() -> void:
	_spawn_chairs()
	if GameState.has_flag(solve_flag):
		_solved = true


func _spawn_chairs() -> void:
	var n: int = mini(chair_count, chair_offsets.size())
	for i in range(n):
		var is_rocking := (i == rocking_index)
		var chair := _make_chair(i, is_rocking)
		chair.position = chair_offsets[i]
		add_child(chair)
		_chairs.append(chair)
		# Start the idle sway AFTER the chair is in the tree (create_tween needs it).
		if is_rocking:
			var tw := chair.create_tween().set_loops()
			tw.tween_property(chair, "rotation", 0.12, 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_property(chair, "rotation", -0.12, 0.9).set_trans(Tween.TRANS_SINE)


func _make_chair(idx: int, is_rocking: bool) -> Node2D:
	var root := Area2D.new()
	root.name = "Chair%d" % idx
	root.set_script(load("res://components/ChairHotspot.gd"))
	root.set("verb", "Inspect the chair")
	root.set("puzzle_path", get_path())
	root.set("chair_index", idx)
	# Art pipeline: use a chair sprite if present (rocking one can differ).
	var art_key := "prop_chair_rocking" if is_rocking else "prop_chair"
	# Collision shape for the interaction sensor (always present).
	var shape0 := CollisionShape2D.new()
	var rect0 := RectangleShape2D.new()
	rect0.size = Vector2(18, 20)
	shape0.shape = rect0
	shape0.position = Vector2(0, -5)
	root.add_child(shape0)
	if AssetLibrary.get_texture(art_key) != null:
		AssetLibrary.apply_sprite(root, art_key, [], 6, 24.0)
		return root
	# Visual: a small chair silhouette (placeholder).
	var body := Polygon2D.new()
	body.name = "Visual"
	body.color = Color(0.34, 0.28, 0.20, 1.0)
	# seat + back
	body.polygon = PackedVector2Array([
		Vector2(-7, -2), Vector2(7, -2), Vector2(7, 4), Vector2(-7, 4),  # seat
	])
	root.add_child(body)
	var back := Polygon2D.new()
	back.name = "Back"
	back.color = Color(0.30, 0.24, 0.17, 1.0)
	back.polygon = PackedVector2Array([
		Vector2(-7, -14), Vector2(-4, -14), Vector2(-4, -2), Vector2(-7, -2),
	])
	root.add_child(back)
	# (The idle sway for the rocking chair is started in _spawn_chairs once the
	#  node is inside the tree — create_tween() requires that.)
	return root


## Called by a ChairHotspot child when inspected.
func inspect_chair(idx: int) -> void:
	if not enabled or _solved:
		return
	if idx == rocking_index:
		_win()
	else:
		var line := wrong_lines[_wrong_i % wrong_lines.size()] if wrong_lines.size() > 0 \
			else "Just a chair."
		_wrong_i += 1
		EventBus.note_requested.emit("The Chair", line)


func _win() -> void:
	_solved = true
	enabled = false
	GameState.set_flag(solve_flag)
	if reward_flag != "":
		GameState.set_flag(reward_flag)
	solved.emit()
	EventBus.note_requested.emit("The Rocking Chair", solve_message)
