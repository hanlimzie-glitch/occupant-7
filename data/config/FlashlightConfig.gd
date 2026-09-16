class_name FlashlightConfig
extends Resource
## Data-driven tunables for the flashlight + battery (no magic numbers in code).
## See docs/05_GAMEPLAY_SYSTEMS.md §6.

# --- Battery ----------------------------------------------------------------
@export var max_battery: float = 100.0
@export var start_battery: float = 100.0
## Drain per second while the flashlight is ON.
@export var drain_per_sec: float = 4.0
## Battery restored by one spare-battery pickup.
@export var battery_per_pickup: float = 40.0

# --- Light appearance -------------------------------------------------------
@export var light_energy: float = 1.1
## Cone reach in pixels (texture is scaled to roughly this).
@export var light_range: float = 90.0
## When battery is low, the beam flickers below this fraction of max.
@export var low_battery_fraction: float = 0.2

# --- Ambient darkness (CanvasModulate color when lights matter) --------------
## How dark the world gets with the flashlight off. Lower = darker.
@export var ambient_darkness: Color = Color(0.16, 0.17, 0.2, 1.0)
