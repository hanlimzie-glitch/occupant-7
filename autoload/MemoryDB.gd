extends Node
## MemoryDB — registry of all MemoryFragment resources, keyed by id.
##
## Lets the Journal (and later systems) look up a memory's title/weight from its
## id without hard-coding. Scans data/memories/ at startup. Single responsibility:
## read-only lookup. See docs/10_TECH_ARCHITECTURE.md §5.

const MEMORY_DIR: String = "res://data/memories"

var _by_id: Dictionary = {}   # id -> MemoryFragment


func _ready() -> void:
	_scan()


func _scan() -> void:
	var dir := DirAccess.open(MEMORY_DIR)
	if dir == null:
		push_warning("MemoryDB: cannot open %s" % MEMORY_DIR)
		return
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if not dir.current_is_dir() and file.ends_with(".tres"):
			var res := load("%s/%s" % [MEMORY_DIR, file]) as MemoryFragment
			if res and res.id != "":
				_by_id[res.id] = res
		file = dir.get_next()
	dir.list_dir_end()


func get_fragment(id: String) -> MemoryFragment:
	return _by_id.get(id, null)


func get_title(id: String) -> String:
	var f: MemoryFragment = _by_id.get(id, null)
	return f.title if f else id


func total_count() -> int:
	return _by_id.size()


## All known memory ids (sorted for a stable Memory Room order).
func all_ids() -> Array:
	var ids := _by_id.keys()
	ids.sort()
	return ids
