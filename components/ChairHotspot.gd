extends Area2D
## ChairHotspot — one inspectable chair for ChairPuzzle. Duck-typed interactable
## that forwards `inspect_chair(index)` to its owning ChairPuzzle (composition).

@export var verb: String = "Inspect the chair"
var enabled: bool = true
var puzzle_path: NodePath
var chair_index: int = 0


func _ready() -> void:
	collision_layer = 1 << 3   # interactable layer (4)
	collision_mask = 0
	monitorable = true
	monitoring = false


func focus() -> void:
	if enabled:
		EventBus.emit_interactable_focused(self)


func unfocus() -> void:
	EventBus.emit_interactable_unfocused(self)


func is_focused() -> bool:
	return false


func interact() -> void:
	if not enabled:
		return
	var puzzle := get_node_or_null(puzzle_path)
	if puzzle and puzzle.has_method("inspect_chair"):
		puzzle.inspect_chair(chair_index)
