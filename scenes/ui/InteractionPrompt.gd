extends Control
## Minimal, diegetic interaction prompt. Shows "[E] Verb" near the focused
## interactable and fades out otherwise. See docs/07_UI_UX.md §2.

@onready var _label: Label = $Label

var _target: Node = null


func _ready() -> void:
	modulate.a = 0.0
	EventBus.interactable_focused.connect(_on_focused)
	EventBus.interactable_unfocused.connect(_on_unfocused)
	EventBus.interactable_used.connect(_on_used)


func _process(_delta: float) -> void:
	if _target and is_instance_valid(_target):
		# Convert the target's world position into screen space. On a CanvasLayer
		# the canvas transform already accounts for the active Camera2D.
		# Explicit type: Transform2D * Vector2 isn't inferred with `:=`.
		var screen_pos: Vector2 = get_viewport().get_canvas_transform() * _target.global_position
		global_position = screen_pos - size * 0.5 - Vector2(0, 16)


func _on_focused(interactable: Node) -> void:
	_target = interactable
	if "verb" in interactable:
		_label.text = "[E] %s" % interactable.verb
	_fade(1.0)


func _on_unfocused(interactable: Node) -> void:
	if interactable == _target:
		_target = null
		_fade(0.0)


func _on_used(_interactable: Node) -> void:
	# Brief pulse feedback on use.
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.06)
	tween.tween_property(self, "scale", Vector2.ONE, 0.10)


func _fade(target_alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", target_alpha, 0.15)
