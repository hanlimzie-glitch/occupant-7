extends Node
## SettingsManager — user options + accessibility, persisted to disk.
##
## Sole responsibility: hold settings, load/save them, apply the ones that need
## engine-level action (e.g. audio bus volumes later). See docs/07_UI_UX.md §6.

const CONFIG_PATH: String = "user://settings.cfg"

# --- Accessibility / comfort (see UI/UX doc) --------------------------------
var reduce_distortion: bool = false
var reduce_flashing: bool = false
var show_lucidity_bar: bool = false
var objective_whisper: bool = true

# --- Audio (0.0 .. 1.0) -----------------------------------------------------
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 1.0


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return  # No file yet — keep defaults.
	reduce_distortion = cfg.get_value("accessibility", "reduce_distortion", reduce_distortion)
	reduce_flashing = cfg.get_value("accessibility", "reduce_flashing", reduce_flashing)
	show_lucidity_bar = cfg.get_value("accessibility", "show_lucidity_bar", show_lucidity_bar)
	objective_whisper = cfg.get_value("accessibility", "objective_whisper", objective_whisper)
	master_volume = cfg.get_value("audio", "master", master_volume)
	music_volume = cfg.get_value("audio", "music", music_volume)
	sfx_volume = cfg.get_value("audio", "sfx", sfx_volume)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("accessibility", "reduce_distortion", reduce_distortion)
	cfg.set_value("accessibility", "reduce_flashing", reduce_flashing)
	cfg.set_value("accessibility", "show_lucidity_bar", show_lucidity_bar)
	cfg.set_value("accessibility", "objective_whisper", objective_whisper)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.save(CONFIG_PATH)
