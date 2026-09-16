class_name Level
extends Node2D
## Base level node. Activates Lucidity, handles Setback (no-death failure), and
## applies The Shift (reconfigures atmosphere/entities when ShiftManager fires).
## From later milestones this drives full room re-layouts. See docs §2 & §7-8.

## Lucidity lost on a Setback (see systems doc §7).
const SETBACK_LUCIDITY_COST: float = 30.0

## Where the player wakes after a Setback (a NodePath to a Marker/Node2D).
@export var respawn_point: NodePath
## The CanvasModulate this level uses for ambient darkness (Shift recolors it).
@export var darkness_path: NodePath
## Camera bounds (unified-world levels). When enabled, the player's Camera2D is
## clamped to `camera_limits` so it never shows outside the map. See doc 22.
@export var camera_limit_enabled: bool = false
@export var camera_limits: Rect2 = Rect2()
## Debug hooks (removed before ship).
@export var debug_lucidity_keys: bool = true

var _player: Player
var _darkness: CanvasModulate
var _is_setback: bool = false


func _ready() -> void:
	LucidityManager.reset()
	LucidityManager.set_active(true)
	_player = _find_player(self)
	if darkness_path != NodePath("") and has_node(darkness_path):
		_darkness = get_node(darkness_path) as CanvasModulate
	EventBus.player_caught.connect(_on_player_caught)
	ShiftManager.shift_applied.connect(_on_shift_applied)
	# Apply whatever state the run is currently in (fresh = neutral, or loaded).
	if ShiftManager.current_state:
		_apply_state(ShiftManager.current_state)
	# The "voice of the house": occasional barks + low-lucidity whispers.
	AmbientNarrator.begin()
	_skin_rooms()
	_apply_camera_limits()
	# FIX v0.9.1: Animal theme paw — ensure existing paws are fixed on level load
	call_deferred("_fix_animal_theme_paws")


## Clamp the player's Camera2D to the level bounds (unified-world levels only).
func _apply_camera_limits() -> void:
	if not camera_limit_enabled or _player == null:
		return
	var cam := _player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	cam.limit_left = int(camera_limits.position.x)
	cam.limit_top = int(camera_limits.position.y)
	cam.limit_right = int(camera_limits.position.x + camera_limits.size.x)
	cam.limit_bottom = int(camera_limits.position.y + camera_limits.size.y)


## Art pipeline: tile a floor texture over every room whose "Floor" polygon we can
## read, choosing unit/hall/dark by the placeholder floor colour. If the texture
## file isn't present, rooms keep their coloured polygon (no-op). Walls get a thin
## textured strip along the perimeter when a wall texture exists.
func _skin_rooms() -> void:
	if AssetLibrary.get_texture("floor_unit") == null \
			and AssetLibrary.get_texture("floor_hall") == null \
			and AssetLibrary.get_texture("floor_dark") == null:
		return  # no floor art yet -> keep polygons
	for room in get_children():
		if not (room is Node2D):
			continue
		var floor := room.get_node_or_null("Floor")
		if not (floor is Polygon2D):
			continue
		var poly: PackedVector2Array = floor.polygon
		if poly.size() < 4:
			continue
		var minx := poly[0].x; var maxx := poly[0].x
		var miny := poly[0].y; var maxy := poly[0].y
		for p in poly:
			minx = minf(minx, p.x); maxx = maxf(maxx, p.x)
			miny = minf(miny, p.y); maxy = maxf(maxy, p.y)
		var key := _floor_key_for(floor.color)
		var tex := AssetLibrary.get_texture(key)
		if tex == null:
			continue
		var art := Sprite2D.new()
		art.name = "FloorArt"
		art.texture = tex
		art.centered = false
		art.position = Vector2(minx, miny)
		art.region_enabled = true
		art.region_rect = Rect2(0, 0, maxx - minx, maxy - miny)
		art.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		art.z_index = -10   # under everything
		floor.add_sibling(art)
		floor.visible = false


func _floor_key_for(c: Color) -> String:
	# Match the three placeholder palettes used by the generator (C_UNIT/HALL/DARK).
	if c.b < 0.13:
		return "floor_dark"
	if absf(c.r - 0.12) < 0.02:
		return "floor_hall"
	return "floor_unit"


func _exit_tree() -> void:
	LucidityManager.set_active(false)
	AmbientNarrator.stop()


# --- The Shift --------------------------------------------------------------
func _on_shift_applied(state: LevelState) -> void:
	# A sleep/shift just happened: fade, reconfigure, whisper.
	await _sleep_transition()
	_apply_state(state)


func _apply_state(state: LevelState) -> void:
	if _darkness:
		_darkness.color = state.ambient_color
	# Push entity pressure to all entities, and reset them to spawn so none can
	# "camp" the bed after a sleep/Shift (the building rearranged).
	for entity in get_tree().get_nodes_in_group("entity"):
		if entity.has_method("reset_for_shift"):
			entity.reset_for_shift()
		if entity.has_method("set_aggression"):
			entity.set_aggression(state.entity_aggression, state.entities_passive)
	if state.whisper != "":
		EventBus.shift_started.emit(state.id)  # already emitted, but whisper hook:
		_show_whisper(state.whisper)


func _sleep_transition() -> void:
	# Simple diegetic beat: dim to black and back via SceneRouter's fade owner.
	# We reuse a short pause so the world "resets" unseen.
	await get_tree().create_timer(0.4).timeout


func _show_whisper(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud_whisper")
	if hud and hud.has_method("show_whisper"):
		hud.show_whisper(text)
	else:
		print("[Whisper] ", text)


# --- Setback ----------------------------------------------------------------
func _on_player_caught() -> void:
	if _is_setback or not is_instance_valid(_player):
		return
	_is_setback = true
	_do_setback()


func _do_setback() -> void:
	var target := _get_respawn_position()
	_player.global_position = target
	if _player.is_hidden():
		_player.exit_hide()
	LucidityManager.apply_delta(-SETBACK_LUCIDITY_COST)
	print("[Setback] The Tenant took you. You wake in bed. Lucidity -%d" % int(SETBACK_LUCIDITY_COST))
	await get_tree().create_timer(1.0).timeout
	_is_setback = false


func _get_respawn_position() -> Vector2:
	if respawn_point != NodePath("") and has_node(respawn_point):
		var n := get_node(respawn_point)
		if n is Node2D:
			return (n as Node2D).global_position
	return Vector2.ZERO


func _find_player(node: Node) -> Player:
	if node is Player:
		return node
	for child in node.get_children():
		var r := _find_player(child)
		if r:
			return r
	return null

# FIX v0.9.1: Animal theme paw rendering fix — called deferred after scene is ready
func _fix_animal_theme_paws() -> void:
	if not has_node("/root/AnimalThemeManager"):
		return
	var mgr = get_node("/root/AnimalThemeManager")
	if mgr.has_method("fix_existing_paws"):
		var fixed := mgr.fix_existing_paws(self)
		if fixed > 0:
			print("[AnimalTheme] Fixed %d paw prints (v0.9.1)" % fixed)
	# Also ensure paw prints are in correct group and have correct properties
	for paw in get_tree().get_nodes_in_group("paw_print"):
		if paw is Node2D:
			paw.z_index = 10
			if paw is Sprite2D:
				if paw.modulate.a < 0.35:
					paw.modulate.a = 0.95
				paw.light_mask = 0


func _unhandled_input(event: InputEvent) -> void:
	# All debug keys are gated by the global Debug switch (off for release).
	if not (Debug.ENABLED and debug_lucidity_keys):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				LucidityManager.apply_trauma()
			KEY_2:
				LucidityManager.apply_accept_memory()
			KEY_3:
				LucidityManager.set_source("in_smoke", true)
			KEY_4:
				LucidityManager.set_source("in_smoke", false)
			KEY_5:
				LucidityManager.set_source("in_light", true)
			KEY_6:
				LucidityManager.set_source("in_light", false)
			KEY_9:
				_debug_complete_act()
			KEY_0:
				_debug_force_act3()


## DEBUG: force-set this act's climax flag so the bed will advance on sleep.
## Lets us test act progression without hunting every memory. Remove before ship.
func _debug_complete_act() -> void:
	if has_node("Director"):
		# Set whatever climax flag this act uses (act1_climax / act2_climax).
		GameState.set_flag("act1_climax")
		GameState.set_flag("act2_climax")
		print("[DEBUG] Forced act climax flags set. Sleep in the bed to advance.")
		var hud := get_tree().get_first_node_in_group("hud_whisper")
		if hud and hud.has_method("show_whisper"):
			hud.show_whisper("[DEBUG] Act complete. Return to the bed and sleep.")


## DEBUG: jump straight to Act 3 to test the scene in isolation.
func _debug_force_act3() -> void:
	print("[DEBUG] Jumping directly to Act 3.")
	SceneRouter.change_scene("res://scenes/levels/Act3.tscn")
