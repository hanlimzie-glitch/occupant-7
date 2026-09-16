class_name AnimalThemeConfig
extends Resource
## Config untuk Animal Theme — tuning paw display
## FIX v0.9.1: parameter ini sebelumnya hardcode dan salah (scale 0, alpha 0)

@export var enabled: bool = true
@export var paw_display_height: float = 16.0
@export var paw_min_alpha: float = 0.35
@export var paw_max_alpha: float = 0.95
@export var paw_z_index: int = 10
@export var paw_trail_spacing: float = 24.0
@export var paw_fade_duration: float = 0.3
@export var paw_light_mask: int = 0  # FIX: 0 agar tidak hilang di CanvasModulate gelap
@export var use_texture_for_cards: bool = true  # FIX: true = pakai texture, bukan emoji glyph
@export var animal_symbols: Array[String] = ["paw", "heart", "yarn", "fish", "mouse", "bell"]
