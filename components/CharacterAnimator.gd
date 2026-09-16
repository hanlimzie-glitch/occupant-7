class_name CharacterAnimator
extends AnimatedSprite2D
## CharacterAnimator — builds a 4-direction idle/walk animation from ONE grid
## sprite sheet at runtime, so an artist only has to drop a correctly-laid-out
## PNG (no manual SpriteFrames editing).
##
## Two grid LAYOUTS are supported (see `layout`):
##   * "rows" (DEFAULT — Adam's sheet): one animation PER ROW. Rows are grouped
##     idle-block then walk-block, each block ordered DOWN, UP, LEFT, RIGHT.
##     Columns = the frames of that animation. Adam: 3 cols x 8 rows, frame
##     192x384 -> rows 0-3 idle(down/up/left/right), rows 4-7 walk(...).
##   * "interleaved": each ROW is a direction; idle frames then walk frames share
##     the row (the older 6x4 standard). Kept for flexibility.
##
## Also supports a JSON atlas source (Aseprite/PixelLab) with higher priority.
## If nothing is found, hides itself and returns false so the Player falls back
## to a static sprite / polygon placeholder. See docs/21_ANIMATION_GUIDE.md.

const DIRS := ["down", "up", "left", "right"]   # canonical direction order

## AssetLibrary keys. Priority: JSON atlas (declares its own frames) > grid sheet.
@export var json_key: String = "char_adam_json"
@export var sheet_key: String = "char_adam_sheet"
## "rows" = one anim per row (Adam); "interleaved" = idle+walk share a row.
@export_enum("rows", "interleaved") var layout: String = "rows"
## Frame cell size in px. Adam's sheet: 192 x 384.
@export var frame_w: int = 192
@export var frame_h: int = 384
## Frames per animation.
@export var idle_frames: int = 3
@export var walk_frames: int = 3
@export var idle_fps: float = 4.0
@export var walk_fps: float = 8.0
## Auto-scale the drawn sprite to this on-screen height (px). 0 = no scaling.
@export var display_height: float = 40.0

var _ready_ok: bool = false
var _cur_dir: String = "down"
var _cur_moving: bool = false


## Build the SpriteFrames. Priority: JSON atlas > grid sheet. Returns true if any
## source existed and was sliced; false means "no art — caller uses a fallback".
func setup() -> bool:
	if _setup_from_json():
		_finish()
		return true
	if _setup_from_grid():
		_finish()
		return true
	visible = false
	return false


func _finish() -> void:
	_ready_ok = true
	visible = true
	# Auto-scale big source frames down to the desired on-screen height.
	if display_height > 0.0:
		var src_h := _first_frame_height()
		if src_h > 0.0:
			var f := display_height / src_h
			scale = Vector2(f, f)
	# Start on a sensible default animation.
	if sprite_frames.has_animation("idle_down"):
		play("idle_down")
	else:
		var names := sprite_frames.get_animation_names()
		if names.size() > 0:
			play(names[0])


## Height (px) of the first frame of any animation — for auto-scaling.
func _first_frame_height() -> float:
	for n in sprite_frames.get_animation_names():
		if sprite_frames.get_frame_count(n) > 0:
			var tex: Texture2D = sprite_frames.get_frame_texture(n, 0)
			if tex:
				return float(tex.get_height())
	return 0.0


# --- Source A: grid sheet -----------------------------------------------------
func _setup_from_grid() -> bool:
	var tex := AssetLibrary.get_texture(sheet_key)
	if tex == null:
		return false
	# FIX v0.9.1: Animal theme paw — frame_w/h could be 0 if sheet is small (paw 32px)
	# causing AtlasTexture region 0,0,0,0 → invisible. Fallback to auto-detect.
	var fw := frame_w
	var fh := frame_h
	if fw <= 0 or fh <= 0:
		# Auto-detect from texture size / expected frames
		fw = int(tex.get_width() / max(1, idle_frames))
		fh = int(tex.get_height() / max(1, DIRS.size() * 2))
		if fw <= 0:
			fw = 32
		if fh <= 0:
			fh = 32
	# Use fallback values for this run
	var orig_w := frame_w
	var orig_h := frame_h
	frame_w = fw
	frame_h = fh
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	if layout == "rows":
		# One animation per row. Row blocks: idle (0..3) then walk (4..7),
		# each block ordered down/up/left/right. Cols = frames of that anim.
		for i in range(DIRS.size()):
			_add_row(sf, tex, "idle_" + DIRS[i], i, idle_frames, idle_fps)
		for i in range(DIRS.size()):
			_add_row(sf, tex, "walk_" + DIRS[i], DIRS.size() + i, walk_frames, walk_fps)
	else:
		# Interleaved: each row = a direction; idle cols then walk cols.
		for row in range(DIRS.size()):
			var dir: String = DIRS[row]
			_add_anim(sf, tex, "idle_" + dir, row, 0, idle_frames, idle_fps)
			_add_anim(sf, tex, "walk_" + dir, row, idle_frames, walk_frames, walk_fps)
	sprite_frames = sf
	# Restore original values if they were auto-detected (so inspector doesn't show 0)
	# Actually keep fixed values for this instance — but log fix
	if orig_w <= 0 or orig_h <= 0:
		Debug.log("CharacterAnimator: auto-fixed frame size %dx%d for %s (was %dx%d)" % [fw, fh, sheet_key, orig_w, orig_h])
	return true


## Add an animation whose frames run across COLUMNS of a single row.
func _add_row(sf: SpriteFrames, tex: Texture2D, name: String, row: int,
		count: int, fps: float) -> void:
	sf.add_animation(name)
	sf.set_animation_loop(name, true)
	sf.set_animation_speed(name, fps)
	for col in range(count):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(col * frame_w, row * frame_h, frame_w, frame_h)
		sf.add_frame(name, atlas)


# --- Source B: JSON atlas (Aseprite / PixelLab-via-Aseprite export) ----------
# Supports both Aseprite hash ("frames":{name:{...}}) and array
# ("frames":[{...}]) formats. Animations come from meta.frameTags[].name; we
# normalise tag names to our idle_/walk_ + direction convention where possible,
# but ALSO register the raw tag name so any naming still works.
func _setup_from_json() -> bool:
	var data := AssetLibrary.get_json(json_key)
	if data.is_empty() or not data.has("frames"):
		return false
	var meta: Dictionary = data.get("meta", {})
	var tex := AssetLibrary.get_texture_at(str(meta.get("image", "")), json_key)
	if tex == null:
		return false
	# Flatten frames into an ordered Array of frame-rect dicts.
	var frames: Array = _flatten_frames(data["frames"])
	if frames.is_empty():
		return false
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var tags: Array = meta.get("frameTags", [])
	if tags.is_empty():
		# No tags: treat the whole strip as a single looping "idle_down".
		_add_json_anim(sf, tex, "idle_down", frames, 0, frames.size() - 1)
	else:
		for t in tags:
			var raw: String = str(t.get("name", "anim"))
			var from: int = int(t.get("from", 0))
			var to: int = int(t.get("to", from))
			var canon := _canon_tag(raw)
			_add_json_anim(sf, tex, canon, frames, from, to)
			if canon != raw:
				_add_json_anim(sf, tex, raw, frames, from, to)  # keep raw too
	sprite_frames = sf
	return true


func _flatten_frames(frames_field: Variant) -> Array:
	var out: Array = []
	if frames_field is Array:
		for fr in frames_field:
			out.append(fr)
	elif frames_field is Dictionary:
		# Aseprite hash export keys are filenames; sort for stable order.
		var keys: Array = frames_field.keys()
		keys.sort()
		for k in keys:
			out.append(frames_field[k])
	return out


func _add_json_anim(sf: SpriteFrames, tex: Texture2D, name: String,
		frames: Array, from: int, to: int) -> void:
	if sf.has_animation(name):
		return
	sf.add_animation(name)
	sf.set_animation_loop(name, true)
	var default_fps := walk_fps if name.begins_with("walk") else idle_fps
	sf.set_animation_speed(name, default_fps)
	for i in range(from, to + 1):
		if i < 0 or i >= frames.size():
			continue
		var fr: Dictionary = frames[i]
		var r: Dictionary = fr.get("frame", {})
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(
			float(r.get("x", 0)), float(r.get("y", 0)),
			float(r.get("w", tex.get_width())), float(r.get("h", tex.get_height())))
		sf.add_frame(name, atlas)


## Normalise a tag name to our convention: lowercased, spaces/hyphens -> "_",
## and map common synonyms (e.g. "walk_south" -> "walk_down").
func _canon_tag(raw: String) -> String:
	var s := raw.to_lower().strip_edges().replace("-", "_").replace(" ", "_")
	s = s.replace("south", "down").replace("north", "up")
	s = s.replace("east", "right").replace("west", "left")
	return s


func _add_anim(sf: SpriteFrames, tex: Texture2D, name: String, row: int,
		col_start: int, count: int, fps: float) -> void:
	sf.add_animation(name)
	sf.set_animation_loop(name, true)
	sf.set_animation_speed(name, fps)
	for i in range(count):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2((col_start + i) * frame_w, row * frame_h, frame_w, frame_h)
		sf.add_frame(name, atlas)


## Drive the animation from the player's facing vector + whether it's moving.
func update_from(facing: Vector2, moving: bool) -> void:
	if not _ready_ok:
		return
	var dir := _dir_from(facing)
	if dir == _cur_dir and moving == _cur_moving:
		return
	_cur_dir = dir
	_cur_moving = moving
	var prefix := "walk_" if moving else "idle_"
	play(prefix + dir)


func _dir_from(facing: Vector2) -> String:
	# Cardinal snap: vertical wins ties toward down/up feeling natural top-down.
	if absf(facing.x) > absf(facing.y):
		return "right" if facing.x > 0.0 else "left"
	return "down" if facing.y >= 0.0 else "up"
