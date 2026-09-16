extends CanvasLayer
## FlashbackManager — plays a short PLAYABLE flashback, then returns control.
##
## When a core memory with a flashback_scene is opened, this loads that scene as
## an overlay (the present world is paused underneath), lets the player walk its
## short linear beat, and on completion emits `flashback_finished` so the memory
## choice (ACCEPT/DENY) can appear. See docs/13_SCRIPT_ACT1.md §5.
##
## Design: flashbacks cannot be "lost" — no entities, no fail state. They exist to
## be *experienced*. A sepia tint marks "the past".

signal flashback_finished(memory_id: String)

var _active: bool = false
var _current_id: String = ""
var _tint: ColorRect
var _instance: Node
var _prev_camera: Camera2D   # present-world camera to restore afterwards
var _hidden_hud: CanvasLayer # present HUD hidden during flashback
var _dimmed_modulate: CanvasModulate # present darkness disabled during flashback


func _ready() -> void:
	layer = 64  # sepia tint sits above gameplay, below modal dialogs / fade
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_tint = ColorRect.new()
	_tint.color = Color(0.32, 0.24, 0.14, 0.45)  # warm sepia "past" wash
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tint)
	# The flashback WORLD (Node2D + its own Camera2D) is parented to the scene tree
	# root — NOT under this CanvasLayer — so its camera drives the viewport normally.
	# Only the sepia overlay lives on this layer.


func is_active() -> bool:
	return _active


## Plays `scene_path`; when the flashback scene calls finish(), returns control.
## If the scene can't be loaded, finishes immediately (graceful fallback to text).
func play(memory_id: String, scene_path: String) -> void:
	if _active:
		return
	_current_id = memory_id
	if scene_path == "" or not ResourceLoader.exists(scene_path):
		# No playable scene: nothing to do — behave as text-only.
		flashback_finished.emit(memory_id)
		return
	var packed := load(scene_path) as PackedScene
	if packed == null:
		flashback_finished.emit(memory_id)
		return
	_active = true
	visible = true          # show sepia overlay
	# Remember the present camera so we can restore it when the flashback ends.
	_prev_camera = get_viewport().get_camera_2d()
	# Hide the present HUD (its prompt would otherwise linger over the flashback).
	_hide_present_hud()
	# Disable the present CanvasModulate darkness (else it blackens the flashback
	# too — the past should read as warm/lit, not the building's night).
	_disable_present_darkness()
	# Pause the present world; the flashback (PROCESS_MODE_ALWAYS) keeps running.
	get_tree().paused = true
	_instance = packed.instantiate()
	if _instance.has_signal("finished"):
		_instance.finished.connect(_on_scene_finished)
	# Parent to the active scene so the flashback's Camera2D controls the viewport.
	get_tree().current_scene.add_child(_instance)
	# Force the flashback camera to take over the viewport (else we'd still be
	# looking at the paused present world with the past happening off-screen).
	var cam := _find_camera(_instance)
	if cam:
		cam.make_current()


func _on_scene_finished() -> void:
	_end()


## Flashback scenes may also just call FlashbackManager.finish() directly.
func finish() -> void:
	if _active:
		_end()


func _end() -> void:
	if is_instance_valid(_instance):
		_instance.queue_free()
	_instance = null
	# Restore the present-world camera before unpausing.
	if is_instance_valid(_prev_camera):
		_prev_camera.make_current()
	_prev_camera = null
	# Restore present HUD + darkness.
	if is_instance_valid(_hidden_hud):
		_hidden_hud.visible = true
	_hidden_hud = null
	if is_instance_valid(_dimmed_modulate):
		_dimmed_modulate.visible = true
	_dimmed_modulate = null
	_active = false
	visible = false
	get_tree().paused = false
	flashback_finished.emit(_current_id)
	_current_id = ""


## Depth-first search for a Camera2D inside the flashback instance.
func _find_camera(node: Node) -> Camera2D:
	if node is Camera2D:
		return node
	for child in node.get_children():
		var found := _find_camera(child)
		if found:
			return found
	return null


## Hides the present scene's HUD CanvasLayer (found by group) during the flashback.
func _hide_present_hud() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var hud := scene.get_node_or_null("HUD")
	if hud is CanvasLayer:
		_hidden_hud = hud
		hud.visible = false


## Disables the present scene's CanvasModulate ("Darkness") so it doesn't blacken
## the flashback world too.
func _disable_present_darkness() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var dark := scene.get_node_or_null("Darkness")
	if dark is CanvasModulate:
		_dimmed_modulate = dark
		dark.visible = false
