extends CanvasLayer
## SceneRouter — scene changes with a fade "loading beat".
##
## Sole responsibility: swap the current scene and play the fade transition.
## It owns a full-screen ColorRect on its own CanvasLayer so the fade always
## draws on top of gameplay. See docs/10_TECH_ARCHITECTURE.md §3 & §8.

const FADE_TIME: float = 0.5

var _fade: ColorRect
var _is_transitioning: bool = false


func _ready() -> void:
	layer = 128  # Draw above everything.
	_build_fade_rect()


func _build_fade_rect() -> void:
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


## Fades out, swaps to `target_path`, fades back in.
## Guards against overlapping transitions.
func change_scene(target_path: String) -> void:
	if _is_transitioning:
		return
	if not ResourceLoader.exists(target_path):
		push_error("SceneRouter: scene does not exist: %s" % target_path)
		return
	_is_transitioning = true
	EventBus.scene_transition_started.emit(target_path)

	await _fade_to(1.0)

	var err := get_tree().change_scene_to_file(target_path)
	if err != OK:
		push_error("SceneRouter: failed to change scene (%d): %s" % [err, target_path])

	# One frame so the new scene is in the tree before we reveal it.
	await get_tree().process_frame
	await _fade_to(0.0)

	_is_transitioning = false
	EventBus.scene_transition_finished.emit(target_path)


func _fade_to(target_alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", target_alpha, FADE_TIME)
	await tween.finished
