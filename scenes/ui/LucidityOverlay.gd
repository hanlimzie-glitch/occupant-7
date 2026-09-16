extends ColorRect
## LucidityOverlay — renders the Lucidity post-process shader full-screen.
##
## Listens to LucidityManager and eases the shader `intensity` toward the target
## distortion. Applies accessibility toggles (reduce distortion / flashing).
## See docs/07_UI_UX.md §3 & §6.

var _target_intensity: float = 0.0
var _current_intensity: float = 0.0


func _ready() -> void:
	# Cover the whole viewport, ignore input, sit behind other HUD but above game.
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(1, 1, 1, 1)  # Shader reads screen texture; base color unused.

	_apply_accessibility()
	LucidityManager.distortion_changed.connect(_on_distortion_changed)
	# Initialize from current state.
	_on_distortion_changed(LucidityManager.get_distortion())


func _process(delta: float) -> void:
	if material == null:
		return
	var speed := LucidityManager.config.shader_lerp_speed
	_current_intensity = lerpf(_current_intensity, _target_intensity, clampf(speed * delta, 0.0, 1.0))
	(material as ShaderMaterial).set_shader_parameter("intensity", _current_intensity)


func _on_distortion_changed(amount: float) -> void:
	_target_intensity = amount


func _apply_accessibility() -> void:
	if material == null:
		return
	var mat := material as ShaderMaterial
	# Reduce-distortion halves warp/aberration; reduce-flashing kills grain.
	var warp := 0.4 if SettingsManager.reduce_distortion else 1.0
	var aberr := 0.4 if SettingsManager.reduce_distortion else 1.0
	var grain := 0.0 if SettingsManager.reduce_flashing else 1.0
	mat.set_shader_parameter("warp_enabled", warp)
	mat.set_shader_parameter("aberration_enabled", aberr)
	mat.set_shader_parameter("grain_enabled", grain)
