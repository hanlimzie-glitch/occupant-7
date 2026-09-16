class_name EntityData
extends Resource
## Data-driven definition of an entity's senses & movement.
## Different entities = different data, same FSM (composition, no subclass spam).
## See docs/04_CHARACTER_BIBLE.md §3 and docs/10_TECH_ARCHITECTURE.md §4-5.

@export var display_name: String = "Entity"

# --- Movement ---------------------------------------------------------------
@export var patrol_speed: float = 18.0
@export var chase_speed: float = 34.0

# --- Senses -----------------------------------------------------------------
## Radius (px) within which the player can be sensed at all.
@export var sense_radius: float = 70.0
## How much the entity weights sound vs light when perceiving the player.
@export var sound_weight: float = 1.0
@export var light_weight: float = 1.2
## Awareness (0..1) rises by this * detectability each second while in range.
@export var awareness_gain: float = 1.6
## Awareness decays this fast per second when the player is not perceivable.
@export var awareness_decay: float = 0.8
## Above this awareness the entity becomes ALERTED (chase). Below detect_lose it forgets.
@export var detect_threshold: float = 1.0
@export var detect_lose: float = 0.2
## Seconds spent searching last-known position before returning to patrol.
@export var search_time: float = 4.0
## If true, requires line of sight (no wall between) to perceive the player.
@export var needs_line_of_sight: bool = true
