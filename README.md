# OCCUPANT 7 — Godot Project

Implementation of the horror RPG designed in `../docs`. Engine: **Godot 4.3+**.

## How to open
1. Install Godot 4.3 or newer (standard GDScript build).
2. Godot → Import → select this folder's `project.godot`.
3. Press **F5** to run (main scene is `scenes/main/Boot.tscn`).

## Controls (M1)
| Action | Keys |
|---|---|
| Move | WASD / Arrow keys |
| Sneak | Hold Shift |
| Interact | E / Space |
| Pause | Esc (menu wired in later milestone) |

## What works now (M0 + M1)
- **M0 Skeleton:** project settings (320×180, integer pixel), input map, physics
  layers, autoloads (`EventBus`, `GameState`, `SettingsManager`, `SceneRouter`),
  Boot → MainMenu → Level flow with fade transitions.
- **M1 Movement & Interaction:** top-down `Player` with a composition-based
  finite state machine (`Idle` / `Walk` / `Sneak`), camera follow, an
  `InteractionSensor` + `InteractableComponent` pair, and a minimal diegetic
  interaction prompt HUD. A `TestRoom` demonstrates walls, two interactables
  (Bed, Note), and the full interact pipeline (prints to console).

## Architecture at a glance
- **Autoloads** communicate via `EventBus` signals (decoupled).
- **Composition over inheritance:** `StateMachine` + `State` nodes; `Interactable`
  and sensor are reusable components.
- **Data-driven** resources arrive from M5 (memories, items, level states).
- Full plan: `../docs/10_TECH_ARCHITECTURE.md` (roadmap in §14).

## Tests
`tests/test_game_state.gd` — run the scene to verify GameState save/load
round-trip. GUT integration is scheduled with the later testing pass.

## M2 — Lucidity + Shader (done)
The DREAD engine. `LucidityManager` (autoload) owns a 0–100 meter with state
bands (CLEAR/UNEASE/DISTORTED/FALSE_REALITY). As lucidity drops, a full-screen
post-process shader (`shaders/lucidity.gdshader`) adds vignette, desaturation,
chromatic aberration, edge warp, and grain — the world starts to "lie".
Tunables live in `data/config/lucidity_config.tres` (data-driven).

**Debug keys in the test room:** `1` trauma (−15) · `2` accept memory (+20) ·
`3`/`4` smoke drain on/off · `5`/`6` light regen on/off. Toggle the on-screen
meter via `SettingsManager.show_lucidity_bar`.

## M3 — Flashlight + Battery (done)
Light as a resource. Press **F** to toggle the flashlight (a `PointLight2D` cone).
While on it drains a limited battery and feeds Lucidity regen (`in_light`); the
beam flickers below 20% and dies at 0%. Grab a **BatteryPickup** (blue box, top
right) to refill. The room is dark (`CanvasModulate`) so light matters. Battery
gauge fades in bottom-right only while the light is on. Tunables in
`data/config/flashlight_config.tres`.

> Note: the "light attracts The Tenant" trade-off arrives with M4 (stealth). For
> now light is purely beneficial.

## M4 — Stealth + The Tenant (done)
The first foe — **unkillable**, only avoided. The Tenant (dark silhouette with an
ember) patrols, and a data-driven `DetectionComponent` builds *awareness* of you
based on distance, your noise (Walk > Sneak > Idle), your flashlight (light
attracts it — the M3 trade-off is now real), and line-of-sight. High awareness →
**Chase**; lose it → **Search** last-known spot → **Patrol**.

Escape by **hiding**: step into a HideSpot (brown box) and press **E** (you become
undetectable and the light auto-off); press **E** to leave. Hold **Ctrl** to hold
breath while hidden. Get caught → **Setback**: you wake at the bed with Lucidity
−30 (never a red "Game Over"). Tunables: `data/entities/tenant_data.tres`.

## Controls update
| Action | Keys |
|---|---|
| Hide / leave hide | E (on a HideSpot) |
| Hold breath | Ctrl (while hidden) |

## M5 — Memory + Truth (done)
The REVELATION + JUDGEMENT core. Examine a **memory object** (glowing box) to see a
flashback, then choose **Accept** ("I did this" → Truth up, Lucidity restored) or
**Deny** ("not my fault" → Truth down). `TruthManager` tracks a Truth Level with
Denial / Uncertain / Acceptance bands. Press **J** for the **Journal** (collected
memories + your state of mind). The world pauses while a memory or the journal is
open. Memories are data (`data/memories/*.tres`).

Also: leaving a HideSpot now "steps you out" to where you stood before hiding
(configurable via the spot's `exit_offset`), with a wall check.

## Controls update
| Action | Keys |
|---|---|
| Journal | J |
| Examine memory / choose | E, then click Accept/Deny |

## M6 — The Shift + Bed Save (done)
The signature mechanic. Sleep in the **Bed** (press E) to **save** and trigger a
**Shift**: the building reconfigures based on your Truth Level. Deny memories
(Truth down) and it grows darker and the Tenant more aggressive; accept them
(Truth up) and it settles — the Tenant goes **passive** ("when you stop lying,
they stop demanding"). A whisper line hints the mood on each Shift. States are
data (`data/levels/*.tres`), chosen deterministically by `ShiftManager`.

> M6 shifts atmosphere + entity pressure; full room re-layouts come with level
> content (M8+).

## M7 — Save/Load UI + Polish (done)
Press **Esc** for the **Pause menu** (Resume / Save / Return to Menu). The main
menu now has **Continue** (loads slot 0, disabled with no save). The **Journal**
(J) shows memory titles with **[ACCEPTED]/[DENIED]** badges and a found/total
count. `MemoryDB` registers all memories; `GameState` records each choice and
timestamps saves.

## Controls update
| Action | Keys |
|---|---|
| Pause menu | Esc |

## M8 — Vertical Slice: Act 1 (done)
The systems become an **experience**. `Act1.tscn` links three rooms — **Unit 7**
(wake, bed, photograph memory, office key), the **2nd-floor corridor** (the Tenant
patrols; hide, batteries, an optional letter), and the **Manager's Office** (the
safe/envelope memory, locked until you find the keys). An `Act1Director` runs the
beats: intro → find keys → resolve the two core memories → Act 1 climax (which
changes tone based on your Truth). New Game starts here; TestRoom remains a sandbox.

**Play loop:** wake → take keys + examine photo (Accept/Deny) → brave the corridor
(avoid/hide from the Tenant, grab batteries) → office → open the safe memory →
climax → sleep to Shift & save.

## Roadmap (next)
- Art/audio pass (prompts ready in docs), Act 2 content, cinematic transitions
- **M4** Stealth: DetectionComponent, HideSpot, hold-breath; The Tenant
- **M5** Memory + Truth (ACCEPT/DENY), Journal
- **M6** The Shift (LevelState resources) + bed save
