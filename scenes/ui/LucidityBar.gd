extends ProgressBar
## Optional Lucidity meter. Hidden by default (Lucidity is meant to be *felt*
## via the shader, not read as a number) — shown only when the accessibility
## setting is on. See docs/07_UI_UX.md §2 & §6.


func _ready() -> void:
	visible = SettingsManager.show_lucidity_bar
	value = LucidityManager.get_value()
	EventBus.lucidity_changed.connect(_on_lucidity_changed)


func _on_lucidity_changed(new_value: float) -> void:
	value = new_value
