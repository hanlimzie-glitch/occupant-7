class_name MemoryFragment
extends Resource
## Data-driven definition of a memory the player reconstructs.
## Interacting with a MemoryTrigger shows the flashback then an ACCEPT/DENY choice.
## See docs/05_GAMEPLAY_SYSTEMS.md §4, docs/03_STORY_BIBLE.md §6, docs/13_SCRIPT_ACT1.md.

## How a memory presents its flashback before the choice.
enum Presentation {
	TEXT,       ## text only (cheapest)
	STILL,      ## still image + caption (optional memories)
	PLAYABLE,   ## loads a playable flashback scene (core memories)
}

@export var id: String = ""
@export var title: String = ""
@export_multiline var flashback_text: String = ""
## ACCEPT/DENY prompt copy shown on the two choice buttons / summary.
@export_multiline var accept_text: String = "This is true. I did this."
@export_multiline var deny_text: String = "That wasn't me. Not my fault."
## Magnitude applied to Truth Level (+weight on ACCEPT, -weight on DENY).
@export var truth_weight: int = 10
## Core memories are required to progress an act (accept OR deny both count).
@export var is_core: bool = false
## Lucidity is restored on ACCEPT (per systems doc §1).
@export var restores_lucidity_on_accept: bool = true

# --- Presentation (N1) ------------------------------------------------------
@export var presentation: Presentation = Presentation.TEXT
## For STILL: image shown behind the caption.
@export var still_image: Texture2D
## For PLAYABLE: path to the flashback scene to load (empty = fall back to text).
@export_file("*.tscn") var flashback_scene: String = ""
