class_name LevelState
extends Resource
## Data-driven "configuration" of the building at one Shift step.
##
## The Shift doesn't randomize — each state is authored. ShiftManager chooses the
## next state id from (act, truth band, story flags) and the level applies it.
## In M6 a state adjusts atmosphere + which room variant is active; full room
## re-layouts expand as content lands. See docs/02_WORLD_BIBLE.md §2 and
## docs/05_GAMEPLAY_SYSTEMS.md §2.

@export var id: String = ""
## Human-readable, for the journal/debug.
@export var label: String = ""

# --- Atmosphere applied on Shift ---------------------------------------------
## Ambient darkness (CanvasModulate). Denser/greener the deeper the denial.
@export var ambient_color: Color = Color(0.16, 0.17, 0.2, 1.0)
## Which named room-variant node to activate (level exposes variants).
@export var room_variant: String = "default"

# --- Entity pressure ---------------------------------------------------------
## Multiplier applied to entity aggression/awareness gain this state.
@export var entity_aggression: float = 1.0
## If true, entities go passive (Truth high / acceptance).
@export var entities_passive: bool = false

# --- Flavor ------------------------------------------------------------------
## Line whispered to the player when this state loads (objective/mood).
@export_multiline var whisper: String = ""
