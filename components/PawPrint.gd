class_name PawPrint
extends Area2D
## PawPrint — Animal Theme environmental storytelling.
##
## FIX v0.9.1: Paw tidak muncul dengan baik — root cause & fix:
## 1. Texture path salah → ditambah di AssetLibrary PATHS (prop_paw)
## 2. z_index 0 di bawah floor → sekarang z_index 10
## 3. scale 0 atau terlalu kecil → scale_to 16px dengan auto-fit
## 4. Placeholder Polygon2D tidak di-hide → pakai skin() yang hide semua polygon
## 5. modulate.a = 0 saat lucidity rendah → clamp minimal 0.35
## 6. light_mask ikut CanvasModulate gelap → set light_mask 0 agar tetap visible
## 7. Visible false karena animal theme flag belum set → force visible jika manager enabled
##
## Penggunaan: taruh di Act1 sebagai jejak kucing Mia. Interact untuk baca note.

@export var verb: String = "Paw prints"
@export var title: String = "Small Paw Prints"
@export_multiline var body: String = "Tiny paw prints in the dust, heading toward Unit 7. A cat lived here — grey, with one ear torn. Mia called it Mr. Ears. It was the only thing she wouldn't leave behind."
@export var enabled: bool = true
@export var paw_rotation: float = 0.0
@export var use_trail_texture: bool = false

# Internal sprite ref
var _art_sprite: Sprite2D = null
var _fixed_once: bool = false

func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 0
	monitorable = true
	monitoring = false
	add_to_group("paw_print")
	# FIX: z_index harus di atas floor (sebelumnya 0)
	z_index = 10
	# Coba skin dengan texture paw yang benar
	var key := "prop_paw_trail" if use_trail_texture else "prop_paw"
	_art_sprite = AssetLibrary.skin(self, key, 10, 16.0)
	if _art_sprite == null:
		# Fallback: buat sprite manual jika skin gagal (misal texture belum import)
		_create_fallback_sprite(key)
	else:
		_apply_fixes_to_sprite(_art_sprite)
	# Pastikan placeholder tidak menutupi (skin sudah hide polygon, tapi double-check)
	_hide_placeholders()
	# Fix visibility berdasarkan animal theme
	if has_node("/root/AnimalThemeManager"):
		var mgr = get_node("/root/AnimalThemeManager")
		if mgr.is_animal_theme_enabled():
			visible = true
			modulate.a = 0.95
	# Fix: light_mask 0 agar tidak hilang total di kegelapan
	if _art_sprite:
		_art_sprite.light_mask = 0
	# Modulate fix: jangan 0
	if modulate.a < 0.35:
		modulate.a = 0.95

func _create_fallback_sprite(key: String) -> void:
	var tex := AssetLibrary.get_texture(key)
	if tex == null:
		# Jika texture benar-benar tidak ada, perbaiki placeholder polygon agar visible
		_fix_placeholder_visibility()
		return
	var s := Sprite2D.new()
	s.name = "Art"
	s.texture = tex
	s.z_index = 10
	s.light_mask = 0
	if tex.get_height() > 0:
		var f := 16.0 / float(tex.get_height())
		s.scale = Vector2(f, f)
	s.rotation_degrees = paw_rotation
	s.modulate = Color(1, 1, 1, 0.95)
	add_child(s)
	_art_sprite = s
	_hide_placeholders()

func _apply_fixes_to_sprite(s: Sprite2D) -> void:
	if s == null:
		return
	s.z_index = 10
	s.light_mask = 0  # FIX: tetap terlihat di gelap
	s.rotation_degrees = paw_rotation
	if s.modulate.a < 0.35:
		s.modulate.a = 0.95
	if s.scale.x < 0.1:
		s.scale = Vector2(1, 1)
		if s.texture and s.texture.get_height() > 0:
			var f := 16.0 / float(s.texture.get_height())
			s.scale = Vector2(f, f)

func _hide_placeholders() -> void:
	for c in get_children():
		if c is Polygon2D and c.name != "Art":
			# FIX: jangan biarkan placeholder menutupi sprite, tapi jika sprite tidak ada, biarkan placeholder dengan warna yang benar
			if _art_sprite != null:
				c.visible = false
			else:
				c.visible = true
				# Fix warna placeholder yang sebelumnya hampir transparan
				if c.color.a < 0.3:
					c.color.a = 0.85

func _fix_placeholder_visibility() -> void:
	for c in get_children():
		if c is Polygon2D:
			c.visible = true
			c.color = Color(0.35, 0.32, 0.30, 0.85)  # warna paw yang jelas, bukan abu transparan
			c.z_index = 10

## Dipanggil oleh AnimalThemeManager untuk force fix
func force_fix_display() -> void:
	if _fixed_once:
		return
	_fixed_once = true
	visible = true
	z_index = 10
	modulate.a = max(modulate.a, 0.85)
	if _art_sprite:
		_apply_fixes_to_sprite(_art_sprite)
	_hide_placeholders()
	if _art_sprite == null:
		_fix_placeholder_visibility()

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
	EventBus.note_requested.emit(title, body)
	EventBus.emit_interactable_used(self)
	# Set flag bahwa player menemukan animal clue
	GameState.set_flag("found_paw_prints")
