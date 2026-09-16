extends Node
## AssetLibrary — the drag-and-drop art pipeline.
##
## Maps a LOGICAL KEY (e.g. "char_mia", "portrait_mia", "floor_unit", "prop_door")
## to a res:// path. Components ask for their texture at runtime; if the file
## exists it is used, otherwise the component keeps its polygon PLACEHOLDER. This
## means an artist just drops a correctly-named PNG into res://art/... and it
## appears — no code edits, no level regeneration.
##
## Sole responsibility: resolve + cache art lookups. It renders nothing itself.
## Convention & full file list: see docs/20_ASSET_MANIFEST.md.
##
## Notes:
##  * PNGs must be imported by Godot once (open the editor after adding files).
##  * Missing files are cached as "absent" so we don't retry every frame.

# --- Key -> path map ---------------------------------------------------------
# Keep keys stable; artists rely on these paths. Sizes/specs in the manifest doc.
const PATHS := {
	# Characters (in-world sprites, top-down). Single PNG now; SpriteFrames later.
	"char_adam":     "res://art/characters/adam.png",
	"char_mia":      "res://art/characters/mia.png",
	"char_devon":    "res://art/characters/devon.png",
	"char_tenant":   "res://art/characters/tenant.png",
	"char_npc_generic": "res://art/characters/npc_generic.png",

	# Character ANIMATION sheets (grid: 6 cols x 4 rows, frame 32x48). If present,
	# these take priority over the single-PNG static sprite above.
	# Layout: rows = down/up/left/right; cols = 0-1 idle, 2-5 walk.
	"char_adam_sheet":   "res://art/characters/adam_sheet.png",
	"char_mia_sheet":    "res://art/characters/mia_sheet.png",
	"char_devon_sheet":  "res://art/characters/devon_sheet.png",
	"char_tenant_sheet": "res://art/characters/tenant_sheet.png",

	# Character ANIMATION json atlas (Aseprite / generic "sheet+JSON" export, e.g.
	# via the PixelLab Aseprite plugin). HIGHEST priority: the JSON declares every
	# frame + animation tag itself, so any layout/frame-size works. The matching
	# PNG is found from the JSON's meta.image (sibling file).
	"char_adam_json":   "res://art/characters/adam.json",
	"char_mia_json":    "res://art/characters/mia.json",
	"char_devon_json":  "res://art/characters/devon.json",
	"char_tenant_json": "res://art/characters/tenant.json",

	# Portraits (splash art for the VN dialogue bar, ~96x128 tall).
	"portrait_adam":   "res://art/portraits/adam.png",
	"portrait_mia":    "res://art/portraits/mia.png",
	"portrait_devon":  "res://art/portraits/devon.png",
	"portrait_tenant": "res://art/portraits/tenant.png",

	# Environment (tiles; enable texture repeat to tile across a room).
	"floor_unit":  "res://art/env/floor_unit.png",
	"floor_hall":  "res://art/env/floor_hall.png",
	"floor_dark":  "res://art/env/floor_dark.png",
	"wall":        "res://art/env/wall.png",

	# Props / interactables.
	"prop_bed":       "res://art/props/bed.png",
	"prop_door":      "res://art/props/door.png",
	"prop_memory":    "res://art/props/memory.png",
	"prop_readable":  "res://art/props/readable.png",
	"prop_item":      "res://art/props/item.png",
	"prop_battery":   "res://art/props/battery.png",
	"prop_hidespot":  "res://art/props/hidespot.png",
	"prop_chair":     "res://art/props/chair.png",
	"prop_chair_rocking": "res://art/props/chair_rocking.png",
	"prop_fusebox":   "res://art/props/fusebox.png",
	"prop_fuse":      "res://art/props/fuse.png",
	"prop_musicbox":  "res://art/props/musicbox.png",
	"prop_safe":      "res://art/props/safe.png",
	"prop_cards":     "res://art/props/cards.png",
	# Animal theme — FIX: paw was missing, causing fallback to invisible placeholder
	"prop_paw":       "res://art/props/paw.png",
	"prop_paw_trail": "res://art/props/paw_trail.png",
	"prop_animal_bed": "res://art/props/animal_bed.png",
	"prop_cat_toy":   "res://art/props/cat_toy.png",
}

var _cache: Dictionary = {}   # key -> Texture2D or null (absent)


func has_asset(key: String) -> bool:
	return get_texture(key) != null


## Returns the Texture2D for a logical key, or null if the file isn't present.
func get_texture(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var path: String = PATHS.get(key, "")
	var tex: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_cache[key] = tex
	return tex


## Convenience: create a Sprite2D child for `key` on `host` if the asset exists,
## hide the given placeholder nodes, and return the sprite (or null).
## `scale_to` (px) optionally fits the sprite to a target height.
func apply_sprite(host: Node2D, key: String, placeholders: Array = [],
		z_index: int = 0, scale_to: float = 0.0) -> Sprite2D:
	var tex := get_texture(key)
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.name = "Art"
	s.texture = tex
	s.z_index = z_index
	if scale_to > 0.0 and tex.get_height() > 0:
		var f := scale_to / float(tex.get_height())
		s.scale = Vector2(f, f)
	host.add_child(s)
	for p in placeholders:
		if is_instance_valid(p):
			p.visible = false
	return s


## Loads + parses a JSON file for `key` (e.g. an Aseprite atlas). Returns the
## parsed Dictionary, or an empty Dictionary if the file is missing/invalid.
## Cached like textures.
func get_json(key: String) -> Dictionary:
	var ck := "json:" + key
	if _cache.has(ck):
		return _cache[ck]
	var path: String = PATHS.get(key, "")
	var data: Dictionary = {}
	if path != "" and FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				data = parsed
	_cache[ck] = data
	return data


## Resolves a texture from an ABSOLUTE-or-relative res:// path (used when a JSON
## atlas names its own PNG via meta.image). Falls back to a sibling of `near_key`.
func get_texture_at(path: String, near_key: String = "") -> Texture2D:
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	# Try resolving relative to the JSON file's folder.
	if near_key != "" and PATHS.has(near_key):
		# Explicit types: Dictionary access returns Variant, so `:=` can't infer.
		var base: String = str(PATHS[near_key]).get_base_dir()
		var candidate: String = base.path_join(path.get_file())
		if ResourceLoader.exists(candidate):
			return load(candidate) as Texture2D
	return null


## Like apply_sprite but auto-hides ALL Polygon2D children (the usual polygon
## placeholders) when the art exists. Convenient for scene-defined interactables.
func skin(host: Node2D, key: String, z_index: int = 5, scale_to: float = 0.0) -> Sprite2D:
	if get_texture(key) == null:
		return null
	var placeholders: Array = []
	for c in host.get_children():
		if c is Polygon2D:
			placeholders.append(c)
	return apply_sprite(host, key, placeholders, z_index, scale_to)


## Portrait texture for a speaker name (used by the VN bar). Fuzzy-matched.
func portrait_for(speaker: String) -> Texture2D:
	var s := speaker.to_lower()
	if s.contains("mia") or s.contains("little"):
		return get_texture("portrait_mia")
	if s.contains("devon") or s.contains("tenant"):
		return get_texture("portrait_devon")
	if s.contains("adam") or s == "you":
		return get_texture("portrait_adam")
	return null
