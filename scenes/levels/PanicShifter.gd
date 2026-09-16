class_name PanicShifter
extends Node
## PanicShifter — Act 3 "the building rearranges as you watch". On a timer, it
## toggles the visibility+collision of authored wall variants so corridors open
## and close in real time (a ticking-clock maze). Deterministic cycle (not random
## chaos) so it's learnable. See docs/05_GAMEPLAY_SYSTEMS.md §2 (Panic Shift).

## Groups of segments; each tick advances which group is "solid".
## Assign StaticBody2D nodes (with a child visual) to these NodePaths in the scene.
@export var segment_groups: Array[NodePath] = []
## Seconds between shifts.
@export var interval: float = 3.0
## Start active immediately?
@export var active: bool = true

var _timer: float = 0.0
var _index: int = 0
var _segments: Array[Node] = []


func _ready() -> void:
	for path in segment_groups:
		var n := get_node_or_null(path)
		if n:
			_segments.append(n)
	_apply()  # set initial state


func _process(delta: float) -> void:
	if not active or _segments.is_empty():
		return
	_timer += delta
	if _timer >= interval:
		_timer = 0.0
		_index = (_index + 1) % _segments.size()
		_apply()


## The segment at _index becomes "open" (passable/hidden); others are solid.
func _apply() -> void:
	for i in _segments.size():
		var seg := _segments[i]
		var open := (i == _index)
		if seg is CanvasItem:
			(seg as CanvasItem).visible = not open
		_set_collision_enabled(seg, not open)


func _set_collision_enabled(node: Node, enabled: bool) -> void:
	# Toggle any CollisionShape2D children (deferred = physics-safe).
	for child in node.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred("disabled", not enabled)


func set_active(is_active: bool) -> void:
	active = is_active
