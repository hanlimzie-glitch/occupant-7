extends Label
## WhisperLabel — a single faint line (top area) used for Shift whispers and
## objective hints. Fades in, holds, fades out. Diegetic & unobtrusive.
## See docs/07_UI_UX.md §2.

const HOLD_TIME: float = 3.0

var _tween: Tween


func _ready() -> void:
	add_to_group("hud_whisper")
	modulate.a = 0.0
	# Respect the accessibility toggle.
	if not SettingsManager.objective_whisper:
		set_process(false)


func show_whisper(text_line: String) -> void:
	if not SettingsManager.objective_whisper:
		return
	text = text_line
	if _tween and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.5)
	_tween.tween_interval(HOLD_TIME)
	_tween.tween_property(self, "modulate:a", 0.0, 0.8)
