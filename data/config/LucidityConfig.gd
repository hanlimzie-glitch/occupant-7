class_name LucidityConfig
extends Resource
## Data-driven tunables for the Lucidity system (no magic numbers in code).
## See docs/05_GAMEPLAY_SYSTEMS.md §1.

@export var start_value: float = 80.0
@export var max_value: float = 100.0

# --- Drain rates (per second, unless noted) ---------------------------------
@export var drain_per_sec_near_entity: float = 4.0
@export var drain_per_sec_in_smoke: float = 8.0
@export var drain_on_trauma_event: float = 15.0   # instant

# --- Regen rates ------------------------------------------------------------
@export var regen_per_sec_in_light: float = 3.0
@export var regen_per_sec_near_mia: float = 6.0
@export var regen_on_accept_memory: float = 20.0  # instant

# --- State thresholds (upper bounds are exclusive-ish; see manager) ----------
@export var threshold_clear: float = 70.0        # >= this  -> CLEAR
@export var threshold_unease: float = 40.0       # >= this  -> UNEASE
@export var threshold_distorted: float = 15.0    # >= this  -> DISTORTED, else FALSE_REALITY

# --- Presentation -----------------------------------------------------------
## How quickly the shader intensity eases toward its target (higher = snappier).
@export var shader_lerp_speed: float = 2.5
