extends StaticBody2D
## Obstacle — a solid placeholder prop (table, partition, shelf, etc.) that blocks
## movement and shows a label like "a table". Purely functional placeholder for
## level layout & cover; real art replaces it later. Size + label set via exports
## (the generator writes these). See docs/15_ACT1_FULL_BLUEPRINT.md.

@export var label_text: String = "an object"
@export var box_size: Vector2 = Vector2(24, 16):
	set(value):
		box_size = value
		_apply_size()

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Polygon2D = $Visual
@onready var _label: Label = $Label


func _ready() -> void:
	collision_layer = 1   # world layer — blocks the player (mask 1)
	collision_mask = 0
	_apply_size()
	if _label:
		_label.text = label_text


func _apply_size() -> void:
	if not is_inside_tree():
		return
	var hw := box_size.x * 0.5
	var hh := box_size.y * 0.5
	if _shape and _shape.shape is RectangleShape2D:
		(_shape.shape as RectangleShape2D).size = box_size
	if _visual:
		_visual.polygon = PackedVector2Array([
			Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)
		])
