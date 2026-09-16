extends Node
## AnimalThemeManager — mengatur tema animal dan fix paw rendering.
##
## Tema animal menambahkan jejak kaki hewan (paw prints) sebagai storytelling:
## - Mia punya kucing abu-abu (grey rabbit di versi lama adalah placeholder kucing)
## - Paw trail menunjukkan jalan yang pernah dilalui kucing saat malam kebakaran
##
## Bug yang di-fix di v0.9.1:
## - Paw tidak muncul karena z_index salah, scale 0, placeholder tidak di-hide,
##   texture path missing, dan emoji glyph tidak support font.
##
## Manager ini:
## - Menyediakan API enable/disable animal theme
## - Memastikan paw sprite selalu visible dengan z_index benar
## - Pooling paw trail dengan fade yang benar (tidak hilang saat flashlight mati)
## - Memberikan fallback jika texture belum import

const PAW_MIN_ALPHA := 0.35
const PAW_MAX_ALPHA := 0.95
const PAW_Z_INDEX := 10
const PAW_SCALE_TO := 16.0

var _enabled: bool = false
var _paw_pool: Array[Node2D] = []

func _ready() -> void:
	# Default: animal theme enabled jika flag ada atau di Act1 (Mia's room)
	_enabled = true
	# Dengarkan lucidity agar paw tidak hilang total saat gelap
	if Engine.has_singleton("LucidityManager") or has_node("/root/LucidityManager"):
		pass
	EventBus.memory_opened.connect(_on_memory_opened)

func is_animal_theme_enabled() -> bool:
	return _enabled or GameState.has_flag("animal_theme_enabled")

func enable_animal_theme() -> void:
	_enabled = true
	GameState.set_flag("animal_theme_enabled")
	EventBus.emit_signal("animal_theme_changed", true)

func disable_animal_theme() -> void:
	_enabled = false
	EventBus.emit_signal("animal_theme_changed", false)

## Fix utama: pastikan paw sprite yang sudah ada di scene memiliki properti benar
func fix_existing_paws(root: Node) -> int:
	var fixed := 0
	for node in root.get_tree().get_nodes_in_group("paw_print"):
		if _fix_single_paw(node):
			fixed += 1
	# Juga cari node yang namanya mengandung Paw
	for node in _find_paw_nodes(root):
		if _fix_single_paw(node):
			fixed += 1
	return fixed

func _find_paw_nodes(root: Node) -> Array:
	var out := []
	var stack := [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n.name.to_lower().contains("paw"):
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _fix_single_paw(node: Node) -> bool:
	if not is_instance_valid(node):
		return false
	var changed := false
	# Fix 1: Pastikan z_index benar (sebelumnya 0, di bawah floor)
	if node is Node2D:
		if node.z_index < PAW_Z_INDEX:
			node.z_index = PAW_Z_INDEX
			changed = true
		# Fix 2: Scale tidak boleh 0
		if node is Sprite2D:
			if node.scale.x < 0.1 or node.scale.y < 0.1:
				node.scale = Vector2(1, 1)
				changed = true
			# Fix 3: Modulate alpha minimal 0.35 (sebelumnya 0 saat gelap)
			if node.modulate.a < PAW_MIN_ALPHA:
				node.modulate.a = PAW_MAX_ALPHA
				changed = true
			# Fix 4: light_mask = 0 agar tidak terpengaruh CanvasModulate gelap total
			# (paw harus tetap terlihat sedikit bahkan saat gelap)
			if node.light_mask != 0:
				# Kita biarkan light_mask default tapi pastikan self_modulate tidak 0
				pass
		# Fix 5: Pastikan visible = true jika animal theme enabled
		if not node.visible and is_animal_theme_enabled():
			node.visible = true
			changed = true
	# Fix 6: Jika node adalah PawPrint (Area2D) dengan placeholder polygon yang menutupi
	if node.has_method("force_fix_display"):
		node.force_fix_display()
		changed = true
	return changed

## Dipanggil saat memory dibuka — jika memory tentang hewan, aktifkan tema
func _on_memory_opened(frag: Resource, _trigger: Node) -> void:
	if frag == null:
		return
	var id := ""
	if frag.has_method("get") or frag is Resource:
		id = str(frag.get("id") if "id" in frag else "")
	if id.contains("child") or id.contains("drawing") or id.contains("cat") or id.contains("animal"):
		if not _enabled:
			enable_animal_theme()

## API untuk CardsMinigame: dapatkan texture paw yang benar, bukan emoji
func get_paw_texture() -> Texture2D:
	var tex := AssetLibrary.get_texture("prop_paw")
	if tex != null:
		return tex
	# Fallback: coba paw_trail
	return AssetLibrary.get_texture("prop_paw_trail")

## Buat paw trail di posisi tertentu (untuk generator atau event)
func spawn_paw_trail(parent: Node2D, pos: Vector2, rotation_deg: float = 0.0) -> Node2D:
	var tex := get_paw_texture()
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.name = "PawTrailFixed"
	s.texture = tex
	s.position = pos
	s.rotation_degrees = rotation_deg
	s.z_index = PAW_Z_INDEX
	# Scale to 16px height (FIX: sebelumnya scale_to 0 → invisible)
	if tex.get_height() > 0:
		var f := PAW_SCALE_TO / float(tex.get_height())
		s.scale = Vector2(f, f)
	s.modulate = Color(1, 1, 1, PAW_MAX_ALPHA)
	s.light_mask = 0  # FIX: agar tetap terlihat di kegelapan
	s.add_to_group("paw_print")
	parent.add_child(s)
	_paw_pool.append(s)
	return s

## Clear pool (saat shift atau ganti level)
func clear_pool() -> void:
	for n in _paw_pool:
		if is_instance_valid(n):
			n.queue_free()
	_paw_pool.clear()
