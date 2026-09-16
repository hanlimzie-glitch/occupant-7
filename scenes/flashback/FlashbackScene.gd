class_name FlashbackScene
extends Node2D
## Base for a short PLAYABLE flashback (the past). No entities, no fail state —
## the player walks a small linear space, triggers caption beats, performs one
## key act, then it ends. Emits `finished` for FlashbackManager.
## See docs/13_SCRIPT_ACT1.md §5.
##
## This base provides: a caption line + a helper to end. Concrete flashbacks add
## their own layout, a small player stand-in, and beat triggers.

signal finished()

@onready var _caption: Label = get_node_or_null("Caption")


func _ready() -> void:
	# Flashbacks keep running while the present world is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_caption(text: String) -> void:
	if _caption:
		_caption.text = text
		_caption.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_property(_caption, "modulate:a", 1.0, 0.4)


## Concrete flashbacks call this once the key act is done.
func end_flashback() -> void:
	finished.emit()
