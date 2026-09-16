# OCCUPANT 7 — ART DROP FOLDER

Drop correctly-named PNGs here and they appear in-game automatically
(via the AssetLibrary autoload). No code changes needed.

- characters/  → top-down in-world sprites (adam, mia, devon, tenant, npc_generic)
- portraits/   → VN dialogue splash art (adam, mia, devon, tenant) ~96x128
- env/         → tiles: floor_unit, floor_hall, floor_dark, wall
- props/       → bed, door, memory, readable, item, battery, hidespot, chair,
                 chair_rocking, fusebox, fuse, musicbox, safe, cards,
                 paw, paw_trail, animal_bed, cat_toy (animal theme — FIX v0.9.1: paw now visible)

EXACT filenames, sizes, palette, and per-asset prompts: docs/20_ASSET_MANIFEST.md
After adding files, OPEN the project in Godot once so it imports them.
