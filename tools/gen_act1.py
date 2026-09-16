#!/usr/bin/env python3
"""Act 1 level generator — builds a labyrinthine floor plan as data, emits Act1.tscn.

Why a generator? Hand-editing the .tscn kept producing coordinate bugs (doors
outside rooms, markers in the wrong place, wall gaps). Encoding the layout as data
and computing geometry guarantees correctness, and lets us validate:
  * every door sits inside its room
  * every arrival marker sits inside its target room
  * walls form a full solid perimeter (doors teleport)
  * NO interactable/note is placed in front of a door (user request)
"""

import os as _os
# UNIFIED (Model B) is now the REAL Act 1: a WALKABLE world — rooms joined by
# physical corridors, wall openings instead of teleport doors, DoorLeaf gates for
# locks, camera limits. Set GEN_TELEPORT=1 to emit the old teleport version to a
# separate file (Act1_teleport.tscn) for reference/rollback.
UNIFIED = _os.environ.get("GEN_TELEPORT", "0") != "1"

OUT = "scenes/levels/Act1.tscn" if UNIFIED else "scenes/levels/Act1_teleport.tscn"
WALL_T = 6
DOOR_INSET = 12
MARKER_INSET = 40
CONTENT_MIN_DOOR_DIST = 44  # notes/interactions must be this far from any door
OBSTACLE_MIN_DOOR_DIST = 60 # obstacles must be even further (keep paths clear)
OPENING_HALF = 30           # half-width of a corridor opening / doorway (unified)
CORRIDOR_HALF = 28          # half-width of a corridor filling a gap (unified)

# --- ROOMS: name -> (cx, cy, half_w, half_h, label, floor_color) --------------
# Rooms enlarged (~1.8x) so the player can actually maneuver / flee entities.
C_UNIT = (0.152, 0.176, 0.180)
C_HALL = (0.120, 0.140, 0.155)
C_DARK = (0.105, 0.113, 0.125)
rooms = {
    # === SECOND FLOOR — a larger labyrinth: long spine + loop + branches ======
    # Horizontal spine (west -> east) at y=0. Halls merged into fewer, bigger rooms.
    "Unit7":     (-1250, 0,   150, 120, "UNIT 7",  C_UNIT),   # START
    "HallW":     (-800,  0,   290, 65,  "",        C_HALL),   # merged: HallW+HallWJ
    "HallC":     (165,   0,   585, 70,  "",        C_HALL),   # merged: HallCW+HallC+HallCE+HallE
    "Unit5":     (1000,  0,   150, 110, "UNIT 5",  C_UNIT),
    # West branch (dummy units, one locked)
    "Unit4":     (-600, -300, 140, 100, "UNIT 4",  C_UNIT),
    "Unit3":     (-600, -580, 140, 100, "UNIT 3",  C_DARK),   # dummy, LOCKED
    # North branch + loop
    "HallN":     (0,    -300, 55,  150, "",        C_HALL),   # long vertical hall
    "Unit6":     (0,    -580, 150, 110, "UNIT 6",  C_UNIT),
    "RecRoom":   (300,  -300, 140, 110, "COMMON ROOM", C_UNIT), # was HallNE, now a room
    "Unit8":     (340,  -580, 160, 120, "UNIT 8",  C_DARK),   # chair puzzle
    "Unit9":     (1000, -300, 140, 100, "UNIT 9",  C_DARK),   # dummy, LOCKED
    # South wing
    "HallS":     (0,    320,  190, 70,  "",        C_HALL),   # now a wide rectangle
    "Bathroom":  (-380, 320,  130, 95,  "LAVATORY",C_UNIT),
    "Closet":    (-700, 320,  100, 80,  "CLOSET",  C_DARK),   # dummy
    "Laundry":   (380,  320,  130, 95,  "LAUNDRY", C_UNIT),
    # === GROUND FLOOR ========================================================
    "Stairwell": (0,    620,  70,  120, "STAIRWELL", C_HALL),
    "RoofAcc":   (320,  620,  120, 90,  "ROOF ACCESS", C_DARK), # dummy, LOCKED (no key in Act 1)
    "Lobby":     (0,    900,  200, 130, "LOBBY",   C_UNIT),
    "Office":    (520,  900,  150, 110, "OFFICE",  C_DARK),   # LOCKED (office key)
    "Storage":   (-520, 900,  150, 110, "STORAGE", C_DARK),
    "Records":   (900,  900,  150, 110, "RECORDS", C_DARK),   # dummy, LOCKED
    "Boiler":    (0,    1200, 160, 110, "BOILER ROOM", C_DARK), # dummy, dark
}

# --- BIG / IRREGULAR ROOMS ----------------------------------------------------
# A "big room" is several EQUAL-SIZE, grid-aligned cells sharing a group. The
# wall generator OMITS walls on edges shared by two sibling cells, so the cells
# merge into ONE navigable space with an irregular outline (L / T / + / X / ...).
# There is NO teleport door between sibling cells — the player just walks. Doors
# only connect a big-room cell to the OUTSIDE (normal teleport doors).
# Each cell is registered as an ordinary room below, so all other machinery
# (doors, markers, content, obstacles, validation) treats it uniformly.
#
# Rules that keep geometry correct:
#   * all cells in a group share the SAME (half_w, half_h)
#   * cells are placed on a grid step of (2*half_w, 2*half_h) so shared edges
#     match exactly -> clean openings, sealed concave corners.
big_rooms = {
    # GALLERY — an L-shape on the 2nd floor, east of Unit 5 (genuinely large).
    "Gallery": {
        "cell": (150, 120), "label": "GALLERY", "labeled": "Gallery", "color": C_UNIT,
        "cells": {
            "Gallery":  (1380, 0),      # corner
            "GalleryN": (1380, -240),   # north arm
            "GalleryE": (1680, 0),      # east arm
        },
    },
    # ATRIUM — a PLUS-shape on the ground floor, below the Boiler (very large).
    "Atrium": {
        "cell": (140, 110), "label": "ATRIUM", "labeled": "Atrium", "color": C_HALL,
        "cells": {
            "Atrium":  (0, 1650),       # center
            "AtriumN": (0, 1430),       # north arm (connects up to Boiler)
            "AtriumS": (0, 1870),       # south arm
            "AtriumE": (280, 1650),     # east arm
            "AtriumW": (-280, 1650),    # west arm
        },
    },
    # WARD — a T-shape on the 2nd floor, far north-west (dark, dead-end wing).
    # Placed clear of Unit3/Unit4 (was overlapping Unit3 -> door bug).
    "Ward": {
        "cell": (150, 115), "label": "WEST WARD", "labeled": "Ward", "color": C_DARK,
        "cells": {
            "WardW": (-1550, -620),
            "Ward":  (-1250, -620),     # T junction
            "WardE": (-950,  -620),
            "WardS": (-1250, -390),     # stem (teleport door up from Unit 4)
        },
    },
}

# Merge big-room cells into the ordinary `rooms` table + record grouping.
room_group = {}       # cellname -> group name
group_centers = {}    # group -> set of (round(cx), round(cy)) for neighbour lookup
for _bname, _b in big_rooms.items():
    _hw, _hh = _b["cell"]
    group_centers[_bname] = set()
    for _cname, (_cx, _cy) in _b["cells"].items():
        _lbl = _b["label"] if _cname == _b["labeled"] else ""
        rooms[_cname] = (_cx, _cy, _hw, _hh, _lbl, _b["color"])
        room_group[_cname] = _bname
        group_centers[_bname].add((round(_cx), round(_cy)))

OPP = {"N": "S", "S": "N", "E": "W", "W": "E"}

# --- CONNECTIONS: (roomA, edgeA, roomB[, lockA_flag]) --------------------------
# A door is placed on edgeA of A (→ arrival in B) and on the opposite edge of B
# (→ arrival in A). Optional 4th item = required_flag on the A→B door.
# Optional 5th item = custom locked message (defaults to the manager-keys line).
LOCK_MASTER = "has_master_key"   # flag never granted in Act 1 -> permanently locked
connections = [
    # --- Second-floor spine (fewer, bigger halls) ---
    ("Unit7",  "E", "HallW"),
    ("HallW",  "E", "HallC"),
    ("HallC",  "E", "Unit5"),
    # --- West branch (dummy + locked dead end) ---
    ("HallW",  "N", "Unit4"),
    ("Unit4",  "N", "Unit3", LOCK_MASTER,
        "Unit 3. The lock is painted over. Whatever's in here stays in here."),
    # --- North branch + loop (RecRoom was HallNE) ---
    ("HallC",  "N", "HallN"),
    ("HallN",  "N", "Unit6"),
    ("HallN",  "E", "RecRoom"),   # loop leg 1
    ("RecRoom", "S", "HallC"),    # loop leg 2 (closes the cycle)
    ("RecRoom", "N", "Unit8"),    # chair-puzzle room (dead end)
    ("Unit5",  "N", "Unit9", LOCK_MASTER,
        "Unit 9. Sealed. A strip of hazard tape crosses the frame."),
    # --- South wing ---
    ("HallC",  "S", "HallS"),
    ("HallS",  "W", "Bathroom"),
    ("Bathroom","W", "Closet"),   # small dummy room off the lavatory
    ("HallS",  "E", "Laundry"),   # dead end
    ("HallS",  "S", "Stairwell"),
    # --- Ground floor ---
    ("Stairwell", "E", "RoofAcc", LOCK_MASTER,
        "Roof access. The padlock is rusted shut. No way up tonight."),
    ("Stairwell", "S", "Lobby", "power_restored",
        "The stairs down are pitch black and the emergency door is mag-locked. No power, no way down."),
    ("Lobby",  "E", "Office", "has_office_key"),   # office: opens with the found key
    ("Lobby",  "W", "Storage"),
    ("Lobby",  "S", "Boiler"),
    ("Office", "E", "Records", LOCK_MASTER,
        "Records room. Locked from the far side. Someone didn't want these read."),
    # --- Big irregular rooms (single teleport door each into the L/+/T space) ---
    ("Unit5",  "E", "GalleryE"),          # into the L-shaped GALLERY (east arm)
    ("Unit4",  "W", "WardS"),             # into the T-shaped WEST WARD (stem)
    ("Boiler", "S", "AtriumN"),           # into the +-shaped ATRIUM (north arm)
]

# --- CONTENT: (room, dx, dy, kind, params) ------------------------------------
# dx,dy are offsets from room center. Placed away from edges/doors on purpose.
content = [
    # === UNIT 7 (start) =======================================================
    ("Unit7", -100, -80, "bed", {"advance_flag": "act1_climax",
        "next_scene": "res://scenes/levels/Act2.tscn"}),
    ("Unit7",  100, -80, "memory", {"frag": "photograph", "verb": "The photograph"}),
    ("Unit7",  110,  80, "memory", {"frag": "keyring", "verb": "Examine keys"}),
    ("Unit7",  0,    0,  "playerstart", {}),
    ("Unit7", -100,  85, "read", {"verb": "The wall",
        "title": "Crayon on the Wall",
        "body": "Low on the wall, a child's crayon drawing half-scrubbed away: a house, a mother, a girl, a grey rabbit with one ear. You can't look at it for long."}),
    # FIX v0.9.1: Animal theme paw prints — now with correct texture and z_index
    ("Unit7",  40,  90, "paw", {"verb": "Paw prints", "title": "Cat Paw Prints", "body": "Tiny grey paw prints leading to the wardrobe. Mr. Ears — Mia's cat — always hid there during storms. One ear torn, just like the rabbit in the drawing. Maybe the rabbit was always a cat."}),
    ("Unit7", -40,  90, "paw", {"verb": "More prints", "title": "Faded Prints", "body": "The prints fade near the window. A child's handprint beside them, small, pressing outward — as if she was trying to let the cat out, or keep something else in."}),
    # === SPINE HALLWAYS (long, mostly empty to feel like a maze) ==============
    ("HallW", 120, 30, "read", {"verb": "Directory",
        "title": "Floor Directory",
        "body": "A cracked glass directory. UNITS 3-9, LAVATORY, LAUNDRY. Half the little name-slots are empty. Yours isn't listed at all."}),
    ("HallC", -400, 30, "battery", {}),
    ("HallC", -280, 35, "read", {"verb": "Water stain",
        "title": "Water Stain",
        "body": "A brown bloom spreads across the ceiling, shaped — if you stare — like a small hand pressed flat."}),
    ("HallC", 430, -30, "battery", {}),
    ("Lobby", -60, 60, "battery", {}),
    # === LUCID TENANT (NPC) — grants the 'complaint' memory by conversation ===
    ("Unit4", 60, 40, "npc", {"speaker": "The Tenant",
        "verb": "Speak", "after": "grant_memory", "frag": "complaint",
        "art_key": "char_devon", "side": "right",
        "color": (0.30, 0.24, 0.22), "height": 30,
        "repeat": "\"...the alarm never came. It never came.\"",
        "lines": [
            "The figure by the window doesn't turn. Its edges are burnt, but its voice is almost gentle.",
            "\"You're the manager. I know your walk. I heard it on the stairs a hundred times.\"",
            "\"I'm Devon. Unit six. I wrote to you — three times. The smoke alarm in the hall was dead. I asked you to fix it.\"",
            "\"You signed a paper that said you had. I kept my copy. Tenants always keep copies.\"",
            "\"I wasn't even the one who needed it. It was for her. The little girl in seven. Her mother worked nights.\"",
            "It presses something into your hand: a folded complaint slip, your signature at the bottom.",
        ],
        # Devon's repeat lines evolve: from bitter, to weary, to something like peace.
        "bands": {
            "denial": [
                "Devon is still at the window, watching a street that burned years ago.",
                "\"You tell yourself it was one letter. One little slip of paper.\"",
                "\"I counted the exits every night after that. Habit. A dead alarm makes you count things.\"",
            ],
            "neutral": [
                "He turns his head slightly. The burnt side catches the light.",
                "\"You're remembering now. Good. It's lonely being the only one who does.\"",
                "\"I got out, you know. I was on the stairs. I heard her knocking. I went back up.\"",
            ],
            "acceptance": [
                "Devon looks almost solid now, almost a man again.",
                "\"You could have opened that door. You had keys to every door in the building.\"",
                "\"I couldn't. The handle was already too hot. But you — you were right there.\"",
                "\"I'm not angry anymore. I'm just tired. Finish it. Let her out, if you still can.\"",
            ],
        }}),
    ("Unit4", -70, -40, "read", {"verb": "Old calendar", "clue_id": "ledger_c", "clue_val": "9",
        "title": "Calendar (clue 3/3)",
        "body": "A calendar frozen on the month of the fire. The 9th is circled twice, hard, in red — an inspection that was signed off but never happened. No note says why."}),
    # A tenant lurks in the Boiler Room (a dummy room), guarding the Atrium door.
    ("Boiler", 60, 40, "tenant", {}),
    ("Boiler", -70, -40, "hide", {}),
    # === NORTH BRANCH + LOOP ==================================================
    ("HallN", -20,  90, "battery", {}),
    ("HallN",  20, -90, "item", {"verb": "Take spare battery", "sets_flag": "found_tape_battery",
        "take_message": "A spare battery. Might fit an old tape player."}),
    # Stealth encounter 2: a Tenant patrols the northern loop.
    ("RecRoom", 40,  20,  "tenant", {}),
    ("RecRoom",-90, 55,  "hide", {}),
    # The common room now tells its own story: a memory + environmental lore.
    ("RecRoom",-95, -55, "memory", {"frag": "common_room", "verb": "The old piano"}),
    ("RecRoom", 95, -55, "read", {"verb": "Activity board",
        "title": "Activity Board",
        "body": "A cork board of faded sign-up sheets. 'FRIDAY MOVIE NIGHT.' 'KIDS' CHOIR — TUES 4PM.' 'HEAT'S OUT AGAIN — WHO DO WE CALL??' The last one is unsigned. Nobody called. The room went cold, then quiet."}),
    ("RecRoom", 95, 55, "read", {"verb": "Dead television",
        "title": "The Television",
        "body": "An old TV, unplugged, yet the screen holds a faint grey glow. If you watch long enough, you can almost see a newsreader mouthing a date and a street name you know too well."}),
    # === MIA (NPC) — invites Adam to play Memory Cards -> childs_drawing memory
    ("Unit6", -100, 55, "npc", {"speaker": "The Little One",
        "verb": "Talk to her", "after": "launch_cards",
        "art_key": "char_mia", "anim_sheet_key": "char_mia_sheet", "side": "left",
        "reward_flag": "mia_cards_won", "frag": "childs_drawing",
        "sets_flag_on_talk": "heard_song",
        "pairs": 4, "cards_intro": "Turn them over. Find the pairs, like me!",
        "color": (0.62, 0.55, 0.70), "height": 13,
        # First conversation (before the card game). Voice: innocent 6-year-old.
        "lines": [
            "A small girl sits cross-legged on the floor, laying out cards face-down. She doesn't look up, but she knows you're there.",
            "\"You're the fixing man. You fix the lights and the sinks and the loud pipes.\"",
            "\"Do you want to play? Mama's at work. She works nights. She'll be back soon.\"",
            "\"It's a matching game. You have to remember where things are. I'm the best at remembering.\"",
            "She hums a little tune while she deals — low, low, high... 'There's a box downstairs that plays it. But it's broken. You could fix it. You fix things.'",
        ],
        # After the card game, her lines EVOLVE with Adam's Truth band: she slowly
        # "remembers" who he really is. This is the emotional core (Char Bible §2).
        "repeat": "\"Play again? You always want to play instead of remember.\"",
        "bands": {
            "denial": [
                "She's laid the cards out again, waiting.",
                "\"You keep saying you don't know me. But you do. You know my door number.\"",
                "\"It's okay if you forgot. Grown-ups forget the important things first. Mama said that.\"",
            ],
            "neutral": [
                "She looks at you a little longer this time, head tilted.",
                "\"You're starting to remember. I can tell. Your face does a sad thing.\"",
                "\"Mama's late. She's really late now. Do you know when she's coming?\"",
            ],
            "acceptance": [
                "She isn't playing with the cards anymore. She's just holding the grey rabbit, watching you.",
                "\"You DO remember. You remember the night the hall got hot.\"",
                "\"I knocked on your door. I knocked and knocked. Number seven. You were right there.\"",
                "\"...It's okay. I'm not scared of you. I just wanted someone to stay.\"",
            ],
        }}),
    ("Unit6",  100, -55, "item", {"verb": "Take cassette", "sets_flag": "found_cassette",
        "take_message": "A dusty cassette, labelled in ballpoint: 'do not erase'."}),
    ("Unit6",  100,  55, "gated", {"frag": "tape", "verb": "Play the tape",
        "required_flags": ["found_cassette", "found_tape_battery"],
        "locked_message": "The tape player is dead, and there's no cassette in it. You need a working cassette and a battery."}),
    # === UNIT 8 — CHAIR PUZZLE (PZ-01) ========================================
    ("Unit8", -110, -75, "read", {"verb": "Look closer",
        "title": "Something Is Wrong",
        "body": "This unit should be empty. But someone arranged chairs in a circle, as if for a meeting no one came to. One of them is moving."}),
    ("Unit8",  20,  30, "chair", {}),
    # === UNIT 5 (east) ========================================================
    ("Unit5",  100,  70, "memory", {"frag": "hollis_recipe", "verb": "A recipe card"}),
    ("Unit5", -100, -60, "read", {"verb": "Unfinished knitting",
        "title": "Unfinished Knitting",
        "body": "A half-finished scarf, needles still in it. Grey wool. Someone meant to come back to it."}),
    # === SOUTH WING ===========================================================
    ("HallS", -120, 40, "hide", {}),
    ("HallS",  60,   0,   "tenant", {}),
    ("HallS",  120,  40, "hide", {}),
    ("Bathroom", -70, -40, "read", {"verb": "Cracked mirror",
        "title": "Cracked Mirror",
        "body": "The mirror is cracked in a spiderweb. In every shard your face is turned slightly away, as if none of them want to look at you."}),
    ("Laundry",  70,  40, "read", {"verb": "Machine drum",
        "title": "The Machine",
        "body": "A washing machine still half-full of grey water. Something small and soft turns over inside. You decide not to open it."}),
    ("Laundry", -70,  50, "battery", {}),
    # Closet: a dummy room made purposeful — the 3rd fuse hides here.
    ("Closet", -40, -30, "item", {"verb": "Take the fuse", "sets_flag": "fuse_3",
        "take_message": "The last fuse, wrapped in a rag on a shelf. Three now."}),
    ("Closet", 40, 40, "read", {"verb": "Meter labels",
        "title": "Fuse Panel Note",
        "body": "A maintenance scrawl by the meters: 'BREAKER FEEDS STAIRWELL + LOBBY. THREE FUSES. DON'T LEAVE IT DARK AGAIN.'"}),
    # === GROUND FLOOR =========================================================
    ("Lobby", 60, 60, "read", {"verb": "Check the clocks",
        "title": "The Clocks",
        "body": "A stack of residents' clocks on the landing, waiting for repair. Every one stopped at 3:47. Even the ones with dead batteries."}),
    # === PZ-06 THE DARK WING (fuse/power) — REQUIRED gate =====================
    # Fuse box on the stairwell landing; 3 fuses hidden in floor-2 rooms that are
    # reachable BEFORE power (Gallery, Ward, Closet). Restores power -> unlocks
    # the door down to the Lobby.
    ("Stairwell", -40, 20, "fuse", {"done_flag": "power_restored",
        "reveal_flag": "found_fuse_box", "fuses": ["fuse_1", "fuse_2", "fuse_3"]}),
    ("Lobby", -150, 70, "read", {"verb": "The mailboxes",
        "title": "The Mailboxes",
        "body": "A wall of little brass doors, most hanging open and empty. One is still locked — 7. Uncollected mail pokes out: a child's drawing, folded small, addressed in crayon to 'THE MANAGER.'"}),
    ("Lobby",  -55,  -40, "match", {"verb": "Sort the mail",
        "solve_flag": "pz05_solved",
        "solve_message": "The names slot into place. Behind the boxes, a maintenance key falls out — and a memory with it."}),
    ("Lobby",  150, -70, "read", {"verb": "Notice board",
        "title": "Notice Board",
        "body": "Yellowed notices. 'RENT DUE.' 'NO SMOKING IN HALLS.' And one low, in a child's hand: 'LOST RABBIT. HIS NAME IS MR EARS. PLEASE.'"}),
    # === PZ-07 THE SONG (optional) — music box in the lobby ===================
    ("Lobby",  60,  -40, "song", {"verb": "The music box",
        "solution": [0, 0, 2, 1, 2, 3], "solve_flag": "pz07_solved",
        "reveal_flag": "heard_song", "frag": "mailbox_letters"}),
    ("Lobby",  150, 55, "read", {"verb": "Old portrait",
        "title": "Ezra Marlowe",
        "body": "The founder's portrait, varnish cracked. However you stand, his painted eyes have already decided what you are."}),
    # === PZ-08 THE LEDGER (optional) — records cabinet, 3-clue deduction lock ==
    ("Storage", 90, -60, "safe", {"node_name": "RecordsCabinet", "verb": "Locked records cabinet",
        "code_from_clues": ["ledger_a", "ledger_b", "ledger_c"],
        "hint": "Three digits. The building keeps its debts in three places.",
        "open_flag": "pz08_solved", "reveal_flag": "found_records_cabinet",
        "frag": "insurance_form"}),
    ("Storage", 90,  60, "battery", {}),
    ("Storage", -90, 60, "hide", {}),
    ("Storage", -90, -60, "read", {"verb": "Water-damaged invoice",
        "title": "Invoice (ledger clue 1/3)", "clue_id": "ledger_a", "clue_val": "5",
        "body": "A soaked repair invoice. Most of it is illegible, but a stamped job number survives: LOT 5. You have the feeling the number matters."}),
    ("Office", 90, 60, "safe", {"verb": "The safe", "code": "0347",
        "hint": "Four digits. The time everything stopped.",
        "open_flag": "safe_opened", "frag": "envelope"}),
    ("Office", -90, 60, "memory", {"frag": "rent_ledger", "verb": "Read ledger"}),
    ("Office", -30, -70, "read", {"verb": "Debt column", "clue_id": "ledger_b", "clue_val": "2",
        "title": "Ledger Margin (clue 2/3)",
        "body": "In the office ledger's margin, one figure is underlined again and again until the pen tore through: the number 2. Beside it, in your own hand: 'this one I can't pay back.'"}),
    ("Office", 0, -70, "read", {"verb": "Sticky note",
        "title": "Sticky Note",
        "body": "A note in your own hand: 'Safe code = the time it happened.' Every clock agrees on that time. 3:47."}),
    ("Boiler", -60, 50, "read", {"verb": "The furnace",
        "title": "The Furnace",
        "body": "The old boiler ticks as if still hot. Scratched into the soot on its door, a single word: WHY."}),

    # === BIG ROOM: GALLERY (L-shape) — extra tenant + wandering dummy NPC ======
    ("GalleryN", 0, -40, "tenant", {}),        # a tenant haunts the north arm
    ("GalleryN", 0, 60, "hide", {}),
    ("Gallery", -90, 70, "read", {"verb": "Faded photographs",
        "title": "The Gallery Wall",
        "body": "Rows of resident portraits, faces bleached to blanks by the fire's light. One frame is empty. The little brass plate beneath reads only: UNIT 7."}),
    ("Gallery", -100, -70, "item", {"verb": "Take the fuse", "sets_flag": "fuse_1",
        "take_message": "A ceramic fuse, still warm. One of three the panel is missing."}),
    ("GalleryE", 90, 0, "battery", {}),
    ("GalleryE", -60, 70, "npc", {"speaker": "A Pacing Man",
        "verb": "Speak", "after": "none", "art_key": "char_npc_generic", "side": "right",
        "color": (0.34, 0.30, 0.28), "height": 30,
        "repeat": "He keeps pacing the same three steps, back and forth.",
        "lines": [
            "A grey man walks the same short line, over and over, never reaching the wall.",
            "\"I always go DOWN when it starts. Down to the lobby, out the front. That's the rule.\"",
            "\"But the stairs keep bringing me back up. Every time. Up, and up.\"",
            "He doesn't look at you. \"Down. You have to go down. Everyone forgets that.\"",
        ]}),

    # === BIG ROOM: ATRIUM (+ shape) — extra tenant + dummy NPC + hides =========
    ("Atrium", 0, 0, "tenant", {}),            # a tenant patrols the crossing
    ("AtriumW", -70, 0, "hide", {}),
    ("AtriumE", 70, 0, "battery", {}),
    ("AtriumS", 0, 70, "read", {"verb": "Dry fountain",
        "title": "The Atrium Fountain",
        "body": "A cracked stone fountain, long dry. Coins still glint at the bottom — wishes no one came back to collect. A child's rain boot sits on the rim."}),
    ("AtriumN", 0, -40, "npc", {"speaker": "The Old Woman",
        "verb": "Speak", "after": "none", "art_key": "char_npc_generic", "side": "right",
        "color": (0.40, 0.38, 0.42), "height": 24,
        "repeat": "\"Warm rooms, dear. Follow the warm rooms.\"",
        "lines": [
            "An old woman sits knitting a scarf that never grows longer. Grey wool.",
            "\"You feel it too, don't you? Some rooms are colder than others.\"",
            "\"The important places are always warm. The kitchen. The mailboxes. Where people waited.\"",
            "\"Cold rooms are just walls pretending. Don't waste your feet on them.\"",
        ]}),

    # === BIG ROOM: WEST WARD (T-shape) — extra tenant + dummy NPC =============
    ("WardW", 0, 60, "battery", {}),
    ("WardW", 80, -60, "item", {"verb": "Take the fuse", "sets_flag": "fuse_2",
        "take_message": "A second ceramic fuse, tucked behind a supply cart."}),
    ("Ward", 0, 60, "tenant", {}),             # a tenant blocks the T junction
    ("WardE", 0, -60, "read", {"verb": "Peeling wallpaper",
        "title": "Under the Wallpaper",
        "body": "The wallpaper has peeled back on itself. Beneath it, another layer, and another — each printed with the same nursery pattern of little grey rabbits."}),
    ("WardS", 0, 70, "npc", {"speaker": "A Boy at the Wall",
        "verb": "Speak", "after": "none", "art_key": "char_npc_generic", "side": "left",
        "color": (0.50, 0.52, 0.58), "height": 16,
        "repeat": "\"...seven. I always stop at seven.\"",
        "lines": [
            "A boy stands facing the corner, counting under his breath.",
            "\"We used to play hide and seek. I was the best. Nobody ever found me.\"",
            "\"The good spots are where the grown-ups don't look. High up, or behind the warm pipes.\"",
            "\"...but she hid too good once. In seven. And nobody found her in time.\"",
        ]}),
]

# Memory fragment id -> .tres path (ext resources)
FRAG_PATHS = {
    "photograph": "res://data/memories/mem_photograph.tres",
    "childs_drawing": "res://data/memories/mem_childs_drawing.tres",
    "keyring": "res://data/memories/mem_keyring.tres",
    "complaint": "res://data/memories/mem_complaint.tres",
    "hollis_recipe": "res://data/memories/mem_hollis_recipe.tres",
    "mailbox_letters": "res://data/memories/mem_mailbox_letters.tres",
    "insurance_form": "res://data/memories/mem_insurance_form.tres",
    "rent_ledger": "res://data/memories/mem_rent_ledger.tres",
    "envelope": "res://data/memories/mem_envelope.tres",
    "tape": "res://data/memories/mem_tape.tres",
}
# Bonus memories rewarded by optional puzzles (NOT part of the 6 core-A1 set the
# THRESHOLD ending needs, so gating them behind puzzles is safe).
FRAG_PATHS["insurance_form"] = "res://data/memories/mem_insurance_form.tres"
FRAG_PATHS["mailbox_letters"] = "res://data/memories/mem_mailbox_letters.tres"
FRAG_PATHS["common_room"] = "res://data/memories/mem_common_room.tres"

# Fixed ext resources (scripts/scenes) -> (type, path)
EXT = {
    "level":  ("Script",      "res://scenes/levels/Level.gd"),
    "player": ("PackedScene", "res://scenes/player/Player.tscn"),
    "hud":    ("PackedScene", "res://scenes/ui/HUD.tscn"),
    "bed":    ("PackedScene", "res://scenes/levels/Bed.tscn"),
    "door":   ("PackedScene", "res://scenes/levels/Door.tscn"),
    "doorleaf":("PackedScene","res://scenes/levels/DoorLeaf.tscn"),
    "memory": ("PackedScene", "res://scenes/levels/MemoryObject.tscn"),
    "hide":   ("PackedScene", "res://scenes/levels/HideSpot.tscn"),
    "battery":("PackedScene", "res://scenes/levels/BatteryPickup.tscn"),
    "tenant": ("PackedScene", "res://scenes/entities/tenant/Tenant.tscn"),
    "director":("Script",     "res://scenes/levels/Act1Director.gd"),
    "read":   ("PackedScene", "res://scenes/levels/ReadableObject.tscn"),
    "lock":   ("PackedScene", "res://scenes/levels/CodeLock.tscn"),
    "seq":    ("PackedScene", "res://scenes/levels/SequencePuzzle.tscn"),
    "obstacle": ("PackedScene", "res://scenes/levels/Obstacle.tscn"),
    "match":  ("PackedScene", "res://scenes/levels/MatchPuzzle.tscn"),
    "gated":  ("PackedScene", "res://scenes/levels/GatedMemory.tscn"),
    "item":   ("PackedScene", "res://scenes/levels/ItemPickup.tscn"),
    "chair":  ("PackedScene", "res://scenes/levels/ChairPuzzle.tscn"),
    "npc":    ("PackedScene", "res://scenes/entities/NPC.tscn"),
    "fuse":   ("PackedScene", "res://scenes/levels/FuseBox.tscn"),
    "song":   ("PackedScene", "res://scenes/levels/SongPuzzle.tscn"),
    "paw":    ("PackedScene", "res://scenes/levels/PawPrint.tscn"),
}

# --- OBSTACLES: (room, dx, dy, w, h, label) -----------------------------------
# Solid placeholder props for cover/blocking. Kept clear of doors by validation.
obstacles = [
    ("Unit7",  30,  40, 60, 30, "a bed frame"),
    ("Unit7", -60,  50, 40, 40, "a wardrobe"),
    ("Unit5",  60,  40, 70, 30, "a dining table"),
    ("Unit5", -60, -40, 40, 40, "a cabinet"),
    ("Unit6",  0,  -55, 70, 30, "a piano"),
    ("Unit6", -80, -40, 40, 40, "a bookshelf"),
    ("Unit8",  70, -40, 40, 40, "a stack of chairs"),
    ("Unit8", -70,  40, 40, 40, "a covered mirror"),
    ("HallC",  0,   0,  40, 40, "a support pillar"),
    ("HallC", -300, -30, 40, 40, "a stacked chairs"),
    ("RecRoom", 0, 0, 60, 30, "a ping-pong table"),
    ("RecRoom", 30, 60, 40, 30, "a sagging couch"),
    ("Lobby", -110, 0,  40, 60, "the front desk"),
    ("Lobby",  110, 40, 60, 30, "a waiting bench"),
    ("Office", 60, -40, 70, 30, "a heavy desk"),
    ("Office",-90, -50, 40, 40, "a filing cabinet"),
    ("Storage", 60, 40, 50, 50, "stacked boxes"),
    ("Storage",-60,-40, 50, 40, "a broken locker"),
    ("Bathroom", 60, 40, 50, 30, "a row of sinks"),
    ("Laundry",-60, -40, 60, 40, "washing machines"),
    # New rooms
    ("Unit4", -60, 45, 50, 30, "a sofa"),
    ("Unit5",  0,  60, 40, 30, "an armchair"),
    ("Boiler", 70, -40, 50, 50, "the boiler tank"),
    ("Records", 0, 0, 60, 60, "toppled shelves"),
    ("RoofAcc", 0, 0, 40, 50, "a locked ladder"),
    ("Unit9", 0, -45, 50, 30, "a stripped bed"),
    # Big-room furniture (kept clear of the shared openings)
    ("Gallery",  90, -60, 40, 40, "a display case"),
    ("GalleryN", 70, 0, 40, 60, "velvet rope stands"),
    ("GalleryE", 0, -70, 70, 30, "a long bench"),
    ("Atrium", 0, -70, 60, 30, "the dry fountain"),
    ("AtriumW", 0, -60, 50, 30, "planters"),
    ("AtriumE", -60, -60, 30, 30, "a potted fern"),
    ("Ward", 70, -60, 40, 40, "an overturned gurney"),
    ("WardW", -70, -60, 40, 40, "a supply cart"),
    ("WardE", -70, 60, 40, 40, "a folded screen"),
]


def _align_coord(room, edge, neighbor):
    """Position a door/marker along an edge so it LINES UP with the neighbor
    room's centre (clamped to this room's edge span, with margin). This lets a
    single wide room host several doors on one edge without overlap, and keeps
    each door visually facing its neighbour."""
    cx, cy, hw, hh, *_ = rooms[room]
    if neighbor is None:
        return cx, cy
    nx, ny, *_ = rooms[neighbor]
    margin = 24
    if edge in ("N", "S"):
        x = min(max(nx, cx - hw + margin), cx + hw - margin)
        return x, cy
    else:  # E / W: align vertically
        y = min(max(ny, cy - hh + margin), cy + hh - margin)
        return cx, y


def edge_door_pos(room, edge, neighbor=None):
    cx, cy, hw, hh, *_ = rooms[room]
    ax, ay = _align_coord(room, edge, neighbor)
    return {
        "N": (ax, cy - hh + DOOR_INSET),
        "S": (ax, cy + hh - DOOR_INSET),
        "W": (cx - hw + DOOR_INSET, ay),
        "E": (cx + hw - DOOR_INSET, ay),
    }[edge]


def edge_marker_pos(room, edge, neighbor=None):
    cx, cy, hw, hh, *_ = rooms[room]
    ax, ay = _align_coord(room, edge, neighbor)
    return {
        "N": (ax, cy - hh + MARKER_INSET),
        "S": (ax, cy + hh - MARKER_INSET),
        "W": (cx - hw + MARKER_INSET, ay),
        "E": (cx + hw - MARKER_INSET, ay),
    }[edge]


def gen():
    ext_lines, ext_id = [], {}
    def add_ext(key, typ, path):
        rid = key
        if rid not in ext_id:
            ext_id[rid] = rid
            ext_lines.append(f'[ext_resource type="{typ}" path="{path}" id="{rid}"]')
        return rid

    for k, (t, p) in EXT.items():
        add_ext(k, t, p)
    for fid, path in FRAG_PATHS.items():
        add_ext("frag_" + fid, "Resource", path)

    sub_lines, sub_id = [], {}
    def add_rect(w, h):
        key = f"rect_{int(w)}_{int(h)}"
        if key not in sub_id:
            sub_id[key] = key
            sub_lines.append(f'[sub_resource type="RectangleShape2D" id="{key}"]')
            sub_lines.append(f"size = Vector2({w}, {h})")
        return key

    nodes = []
    doors_by_room = {}  # room -> list of (x,y) global door positions (for validation)
    markers = []        # (name, gx, gy)
    warnings = []

    # Root
    root_name = "Act1"
    nodes.append(f'[node name="{root_name}" type="Node2D"]')
    nodes.append('script = ExtResource("level")')
    nodes.append('respawn_point = NodePath("Bed")')
    nodes.append('darkness_path = NodePath("Darkness")')
    if UNIFIED:
        # Camera limits = world bounding box (+margin) so it never shows outside.
        _xs, _ys = [], []
        for _cx, _cy, _hw, _hh, *_ in rooms.values():
            _xs += [_cx - _hw, _cx + _hw]; _ys += [_cy - _hh, _cy + _hh]
        _m = 40
        _minx, _maxx = min(_xs) - _m, max(_xs) + _m
        _miny, _maxy = min(_ys) - _m, max(_ys) + _m
        nodes.append("camera_limit_enabled = true")
        nodes.append(f"camera_limits = Rect2({_minx}, {_miny}, {_maxx - _minx}, {_maxy - _miny})")
    nodes.append("")
    nodes.append('[node name="Darkness" type="CanvasModulate" parent="."]')
    nodes.append("color = Color(0.16, 0.17, 0.2, 1)")
    nodes.append("")
    nodes.append('[node name="Director" type="Node" parent="."]')
    nodes.append('script = ExtResource("director")')
    nodes.append("")

    # ========================= UNIFIED PRE-PASS ==============================
    # For a walkable world, precompute WHERE each room's walls must open (one gap
    # per connection, aligned to the neighbour) and the corridor rectangles that
    # bridge the gaps. openings[room] -> list of (edge, along_coord).
    openings = {}          # room -> [(edge, coord)]
    corridors = []         # (gx, gy, w, h) corridor floor+wall rects (global)
    corridor_walls = []    # (gx, gy, w, h) solid side walls for corridors
    leaf_doors = []        # (gx, gy, horizontal?, lock_flag, lock_msg)
    if UNIFIED:
        for conn in connections:
            A, eA, B = conn[0], conn[1], conn[2]
            lock = conn[3] if len(conn) > 3 else None
            lock_msg = conn[4] if len(conn) > 4 else "Locked. You need the manager's keys."
            eB = OPP[eA]
            ax, ay, ahw, ahh, *_ = rooms[A]
            bx, by, bhw, bhh, *_ = rooms[B]
            # For a STRAIGHT corridor both openings must share the SAME perpendicular
            # coordinate. Pick the midpoint of the two room centres, then CLAMP it
            # into the overlap of both rooms' edge spans (with margin) so the gap
            # sits inside both walls.
            marg = OPENING_HALF + 6
            if eA in ("E", "W"):
                # perpendicular axis = Y; find shared y in both rooms' y-span
                lo = max(ay - ahh, by - bhh) + marg
                hi = min(ay + ahh, by + bhh) - marg
                shared = (ay + by) / 2.0
                shared = max(lo, min(hi, shared)) if lo <= hi else (ay + by) / 2.0
                openings.setdefault(A, []).append((eA, shared))
                openings.setdefault(B, []).append((eB, shared))
                ex_a = ax + ahw if eA == "E" else ax - ahw
                ex_b = bx - bhw if eB == "W" else bx + bhw
                x0, x1 = sorted([ex_a, ex_b]); w = x1 - x0
                if w > 1:
                    corridors.append((x0 + w/2, shared, w, OPENING_HALF*2))
                    corridor_walls.append((x0 + w/2, shared - OPENING_HALF, w, WALL_T))
                    corridor_walls.append((x0 + w/2, shared + OPENING_HALF, w, WALL_T))
                    if lock:
                        leaf_doors.append(((x0+x1)/2, shared, True, lock, lock_msg))
            else:
                # perpendicular axis = X; find shared x in both rooms' x-span
                lo = max(ax - ahw, bx - bhw) + marg
                hi = min(ax + ahw, bx + bhw) - marg
                shared = (ax + bx) / 2.0
                shared = max(lo, min(hi, shared)) if lo <= hi else (ax + bx) / 2.0
                openings.setdefault(A, []).append((eA, shared))
                openings.setdefault(B, []).append((eB, shared))
                ey_a = ay + ahh if eA == "S" else ay - ahh
                ey_b = by - bhh if eB == "N" else by + bhh
                y0, y1 = sorted([ey_a, ey_b]); h = y1 - y0
                if h > 1:
                    corridors.append((shared, y0 + h/2, OPENING_HALF*2, h))
                    corridor_walls.append((shared - OPENING_HALF, y0 + h/2, WALL_T, h))
                    corridor_walls.append((shared + OPENING_HALF, y0 + h/2, WALL_T, h))
                    if lock:
                        leaf_doors.append((shared, (y0+y1)/2, False, lock, lock_msg))

    def _wall_segments_with_openings(name, edge, cx, cy, hw, hh, ww, wht):
        """Return list of (x,y,w,h) wall pieces for one edge, split around any
        openings on that edge (unified). Non-unified returns the single wall."""
        segs = []
        edge_openings = [c for (e, c) in openings.get(name, []) if e == edge]
        if edge in ("N", "S"):
            wy = -hh if edge == "N" else hh
            span0, span1 = cx - hw, cx + hw   # global x span of this edge
            cuts = sorted(edge_openings)
            pos = span0
            for oc in cuts:
                left = oc - OPENING_HALF
                if left - pos > 2:
                    segs.append(((pos+left)/2 - cx, wy, left - pos, wht))
                pos = oc + OPENING_HALF
            if span1 - pos > 2:
                segs.append(((pos+span1)/2 - cx, wy, span1 - pos, wht))
            if not cuts:
                segs = [(0, wy, ww, wht)]
        else:
            wx = -hw if edge == "W" else hw
            span0, span1 = cy - hh, cy + hh
            cuts = sorted(edge_openings)
            pos = span0
            for oc in cuts:
                top = oc - OPENING_HALF
                if top - pos > 2:
                    segs.append((wx, (pos+top)/2 - cy, wht, top - pos))
                pos = oc + OPENING_HALF
            if span1 - pos > 2:
                segs.append((wx, (pos+span1)/2 - cy, wht, span1 - pos))
            if not cuts:
                segs = [(wx, 0, wht, ww)]
        return segs

    def _room_lanes(room):
        """Doorway 'keep-clear' lanes for a room (unified): a rect at each opening
        extending LANE px into the room, OPENING_HALF+pad wide. Global coords."""
        lanes = []
        LANE = 78
        pad = 10
        cx, cy, hw, hh, *_ = rooms[room]
        for (e, coord) in openings.get(room, []):
            if e == "N":
                lanes.append((coord - OPENING_HALF - pad, coord + OPENING_HALF + pad, cy - hh, cy - hh + LANE))
            elif e == "S":
                lanes.append((coord - OPENING_HALF - pad, coord + OPENING_HALF + pad, cy + hh - LANE, cy + hh))
            elif e == "W":
                lanes.append((cx - hw, cx - hw + LANE, coord - OPENING_HALF - pad, coord + OPENING_HALF + pad))
            elif e == "E":
                lanes.append((cx + hw - LANE, cx + hw, coord - OPENING_HALF - pad, coord + OPENING_HALF + pad))
        return lanes

    def _rect_hits_lane(gx, gy, w, h, room):
        for (lx0, lx1, ly0, ly1) in _room_lanes(room):
            if gx + w/2 > lx0 and gx - w/2 < lx1 and gy + h/2 > ly0 and gy - h/2 < ly1:
                return (lx0, lx1, ly0, ly1)
        return None

    # Rooms (floor + solid perimeter walls)
    for name, (cx, cy, hw, hh, label, col) in rooms.items():
        nodes.append(f'[node name="{name}" type="Node2D" parent="."]')
        nodes.append(f"position = Vector2({cx}, {cy})")
        nodes.append("")
        # For big-room cells, OMIT walls on edges shared with a sibling cell so
        # the cells merge into one open, irregular space. `open_edges` = which
        # sides to leave open (a sibling sits flush against them).
        open_edges = set()
        grp = room_group.get(name)
        if grp:
            centers = group_centers[grp]
            step_x, step_y = 2 * hw, 2 * hh
            if (round(cx), round(cy - step_y)) in centers: open_edges.add("N")
            if (round(cx), round(cy + step_y)) in centers: open_edges.add("S")
            if (round(cx - step_x), round(cy)) in centers: open_edges.add("W")
            if (round(cx + step_x), round(cy)) in centers: open_edges.add("E")
        # Floor. Normally inset 2px; on OPEN edges extend fully so merged cells
        # show a seamless floor (no dark gap between siblings).
        nodes.append(f'[node name="Floor" type="Polygon2D" parent="{name}"]')
        nodes.append(f"color = Color({col[0]}, {col[1]}, {col[2]}, 1)")
        fl = -hw if "W" in open_edges else -(hw - 2)
        fr =  hw if "E" in open_edges else  (hw - 2)
        ft = -hh if "N" in open_edges else -(hh - 2)
        fb =  hh if "S" in open_edges else  (hh - 2)
        nodes.append(f"polygon = PackedVector2Array({fl}, {ft}, {fr}, {ft}, {fr}, {fb}, {fl}, {fb})")
        nodes.append("")
        # Walls body
        nodes.append(f'[node name="Walls" type="StaticBody2D" parent="{name}"]')
        nodes.append("collision_layer = 1")
        nodes.append("collision_mask = 0")
        nodes.append("")
        walls = [
            ("WTop",   "N", 0, -hh, 2 * hw + WALL_T, WALL_T),
            ("WBot",   "S", 0,  hh, 2 * hw + WALL_T, WALL_T),
            ("WLeft",  "W", -hw, 0, WALL_T, 2 * hh + WALL_T),
            ("WRight", "E",  hw, 0, WALL_T, 2 * hh + WALL_T),
        ]
        for wn, edge, wx, wy, ww, wht in walls:
            if edge in open_edges:
                continue  # shared interior edge -> no wall (cells merge)
            if UNIFIED:
                # Split this edge's wall around any corridor openings, and add a
                # visible wall polygon for each piece (so walls are SEEN).
                segs = _wall_segments_with_openings(name, edge, cx, cy, hw, hh, ww, wht)
                for si, (sx, sy, sw, sh) in enumerate(segs):
                    rid = add_rect(sw, sh)
                    nodes.append(f'[node name="{wn}_{si}" type="CollisionShape2D" parent="{name}/Walls"]')
                    nodes.append(f"position = Vector2({sx}, {sy})")
                    nodes.append(f'shape = SubResource("{rid}")')
                    nodes.append("")
                    nodes.append(f'[node name="{wn}_{si}Vis" type="Polygon2D" parent="{name}"]')
                    nodes.append("color = Color(0.26, 0.28, 0.32, 1)")
                    nodes.append(f"position = Vector2({sx}, {sy})")
                    hvw, hvh = sw/2.0, sh/2.0
                    nodes.append(f"polygon = PackedVector2Array({-hvw}, {-hvh}, {hvw}, {-hvh}, {hvw}, {hvh}, {-hvw}, {hvh})")
                    nodes.append("")
                continue
            rid = add_rect(ww, wht)
            nodes.append(f'[node name="{wn}" type="CollisionShape2D" parent="{name}/Walls"]')
            nodes.append(f"position = Vector2({wx}, {wy})")
            nodes.append(f'shape = SubResource("{rid}")')
            nodes.append("")
        # Label
        if label:
            nodes.append(f'[node name="Label" type="Label" parent="{name}"]')
            nodes.append(f"offset_left = {-hw + 6}.0")
            nodes.append(f"offset_top = {-hh + 4}.0")
            nodes.append(f"offset_right = {-hw + 80}.0")
            nodes.append(f"offset_bottom = {-hh + 14}.0")
            nodes.append("theme_override_font_sizes/font_size = 6")
            nodes.append("theme_override_colors/font_color = Color(0.4, 0.42, 0.46, 1)")
            nodes.append(f'text = "{label}"')
            nodes.append("")

    # ===================== UNIFIED: corridors + door leaves ==================
    if UNIFIED:
        nodes.append('[node name="Corridors" type="Node2D" parent="."]')
        nodes.append("")
        for ci, (gx, gy, w, h) in enumerate(corridors):
            # corridor floor
            nodes.append(f'[node name="CorFloor{ci}" type="Polygon2D" parent="Corridors"]')
            nodes.append("color = Color(0.12, 0.13, 0.15, 1)")
            nodes.append(f"position = Vector2({gx}, {gy})")
            hvw, hvh = w/2.0, h/2.0
            nodes.append(f"polygon = PackedVector2Array({-hvw}, {-hvh}, {hvw}, {-hvh}, {hvw}, {hvh}, {-hvw}, {hvh})")
            nodes.append("")
        # corridor side walls (collision + visual)
        nodes.append('[node name="CorWalls" type="StaticBody2D" parent="Corridors"]')
        nodes.append("collision_layer = 1")
        nodes.append("collision_mask = 0")
        nodes.append("")
        for wi, (gx, gy, w, h) in enumerate(corridor_walls):
            rid = add_rect(w, h)
            nodes.append(f'[node name="CW{wi}" type="CollisionShape2D" parent="Corridors/CorWalls"]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'shape = SubResource("{rid}")')
            nodes.append("")
            nodes.append(f'[node name="CW{wi}Vis" type="Polygon2D" parent="Corridors"]')
            nodes.append("color = Color(0.26, 0.28, 0.32, 1)")
            nodes.append(f"position = Vector2({gx}, {gy})")
            hvw, hvh = w/2.0, h/2.0
            nodes.append(f"polygon = PackedVector2Array({-hvw}, {-hvh}, {hvw}, {-hvh}, {hvw}, {hvh}, {-hvw}, {hvh})")
            nodes.append("")
        # locked doors (DoorLeaf) across the relevant openings
        for di, (gx, gy, horiz, lock, lmsg) in enumerate(leaf_doors):
            nodes.append(f'[node name="Leaf{di}" parent="." instance=ExtResource("doorleaf")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            # leaf spans the opening; horizontal corridor -> vertical leaf & vice versa
            if horiz:
                nodes.append(f"leaf_size = Vector2({WALL_T+2}, {OPENING_HALF*2})")
            else:
                nodes.append(f"leaf_size = Vector2({OPENING_HALF*2}, {WALL_T+2})")
            nodes.append(f'required_flag = "{lock}"')
            esc = lmsg.replace('"', '\\"')
            nodes.append(f'locked_message = "{esc}"')
            nodes.append("")
        # doors_by_room stays empty in unified (content near-door check uses openings)
        for _rn, _ops in openings.items():
            for (_e, _c) in _ops:
                rcx, rcy, *_ = rooms[_rn]
                if _e in ("N", "S"):
                    doors_by_room.setdefault(_rn, []).append((_c, rcy - rooms[_rn][3] if _e=="N" else rcy + rooms[_rn][3]))
                else:
                    doors_by_room.setdefault(_rn, []).append((rcx - rooms[_rn][2] if _e=="W" else rcx + rooms[_rn][2], _c))

    # Connections → doors + markers (TELEPORT MODE ONLY)
    for conn in ([] if UNIFIED else connections):
        A, eA, B = conn[0], conn[1], conn[2]
        lock = conn[3] if len(conn) > 3 else None
        lock_msg = conn[4] if len(conn) > 4 else "Locked. You need the manager's keys."
        eB = OPP[eA]
        # global door positions
        ax, ay, *_ = rooms[A]
        bx, by, *_ = rooms[B]
        dAx, dAy = edge_door_pos(A, eA, B)
        dBx, dBy = edge_door_pos(B, eB, A)
        # arrival markers (global)
        mA_local = edge_marker_pos(A, eA, B); mA = (mA_local[0], mA_local[1])
        mB_local = edge_marker_pos(B, eB, A); mB = (mB_local[0], mB_local[1])
        mA_name = f"m_{A}_from_{B}"
        mB_name = f"m_{B}_from_{A}"
        markers.append((mA_name, mA[0], mA[1]))
        markers.append((mB_name, mB[0], mB[1]))
        # door A->B (child of A, local coords)
        la = (dAx - ax, dAy - ay)
        nodes.append(f'[node name="Door_{A}_{B}" parent="{A}" instance=ExtResource("door")]')
        nodes.append(f"position = Vector2({la[0]}, {la[1]})")
        nodes.append(f'verb = "To {rooms[B][4] or B}"')
        nodes.append(f'target_marker = NodePath("Markers/{mB_name}")')
        if lock:
            nodes.append(f'required_flag = "{lock}"')
            esc_msg = lock_msg.replace('"', '\\"')
            nodes.append(f'locked_message = "{esc_msg}"')
        nodes.append("")
        # door B->A (child of B, local coords)
        lb = (dBx - bx, dBy - by)
        nodes.append(f'[node name="Door_{B}_{A}" parent="{B}" instance=ExtResource("door")]')
        nodes.append(f"position = Vector2({lb[0]}, {lb[1]})")
        nodes.append(f'verb = "To {rooms[A][4] or A}"')
        nodes.append(f'target_marker = NodePath("Markers/{mA_name}")')
        nodes.append("")
        doors_by_room.setdefault(A, []).append((dAx, dAy))
        doors_by_room.setdefault(B, []).append((dBx, dBy))

    # Content
    # UNIFIED pre-pass: nudge any interactable/content out of a doorway lane so it
    # never blocks a corridor mouth (obstacles handled separately below).
    if UNIFIED:
        _relocatable = []
        for _i, (room, dx, dy, kind, p) in enumerate(content):
            if kind in ("playerstart",) or room not in rooms:
                continue
            cx, cy, hw, hh, *_ = rooms[room]
            if _rect_hits_lane(cx + dx, cy + dy, 16, 16, room) is None:
                continue
            placed = False
            for (ndx, ndy) in [(dx*0.5, dy*0.5), (dx*0.3, dy*0.3), (-dx*0.5, dy),
                               (dx, -dy), (-dx, -dy), (dx*0.6, -dy*0.6),
                               (-dx*0.6, dy*0.6), (0, -dy), (-dx, 0), (dx, 0)]:
                if abs(ndx) <= hw - 16 and abs(ndy) <= hh - 16 \
                        and _rect_hits_lane(cx + ndx, cy + ndy, 16, 16, room) is None:
                    content[_i] = (room, ndx, ndy, kind, p)
                    placed = True
                    break
            if not placed:
                warnings.append(f"CONTENT IN LANE (could not relocate): {kind} in {room}")

    player_start = (0, 0)
    for (room, dx, dy, kind, p) in content:
        cx, cy, hw, hh, *_ = rooms[room]
        gx, gy = cx + dx, cy + dy
        # validate: inside room
        if abs(dx) > hw - 8 or abs(dy) > hh - 8:
            warnings.append(f"CONTENT OUT OF BOUNDS: {kind} in {room} offset({dx},{dy})")
        # validate: not in front of a door
        for (ddx, ddy) in doors_by_room.get(room, []):
            if ((gx - ddx) ** 2 + (gy - ddy) ** 2) ** 0.5 < CONTENT_MIN_DOOR_DIST:
                if kind not in ("tenant", "playerstart", "bed"):
                    warnings.append(f"CONTENT NEAR DOOR: {kind} in {room} @({gx},{gy}) close to door({ddx},{ddy})")
        if kind == "playerstart":
            player_start = (gx, gy)
            continue
        if kind == "bed":
            nodes.append(f'[node name="Bed" parent="." instance=ExtResource("bed")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'advance_flag = "{p["advance_flag"]}"')
            nodes.append(f'next_scene = "{p["next_scene"]}"')
            nodes.append("")
        elif kind == "memory":
            nm = f"Mem_{room}_{p['frag']}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("memory")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'fragment = ExtResource("frag_{p["frag"]}")')
            nodes.append(f'verb = "{p["verb"]}"')
            nodes.append("")
        elif kind == "read":
            nm = f"Read_{room}_{abs(dx)}_{abs(dy)}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("read")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'verb = "{p["verb"]}"')
            nodes.append(f'title = "{p["title"]}"')
            body = p["body"].replace('"', '\\"')
            nodes.append(f'body = "{body}"')
            if p.get("clue_id"):
                nodes.append(f'grants_clue_id = "{p["clue_id"]}"')
                nodes.append(f'grants_clue_value = "{p.get("clue_val", "")}"')
            nodes.append("")
        elif kind == "battery":
            nm = f"Battery_{room}_{abs(dx)}_{abs(dy)}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("battery")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append("")
        elif kind == "hide":
            nm = f"Hide_{room}_{abs(dx)}_{abs(dy)}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("hide")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append("")
        elif kind == "tenant":
            nodes.append(f'[node name="Tenant_{room}" parent="." instance=ExtResource("tenant")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append("")
        elif kind == "seq":
            nm = f"Seq_{room}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("seq")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'verb = "{p["verb"]}"')
            nodes.append(f'solve_flag = "{p["solve_flag"]}"')
            nodes.append(f'reward_flag = "{p["reward_flag"]}"')
            msg = p["solve_message"].replace('"', '\\"')
            nodes.append(f'solve_message = "{msg}"')
            nodes.append("")
        elif kind == "safe":
            nm = p.get("node_name", f"Safe_{room}")
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("lock")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'verb = "{p["verb"]}"')
            if p.get("code"):
                nodes.append(f'code = "{p["code"]}"')
            if p.get("code_from_clues"):
                clues = ", ".join(f'"{c}"' for c in p["code_from_clues"])
                nodes.append(f'code_from_clues = Array[String]([{clues}])')
            nodes.append(f'hint = "{p["hint"]}"')
            if p.get("open_flag"):
                nodes.append(f'open_flag = "{p["open_flag"]}"')
            if p.get("reveal_flag"):
                nodes.append(f'reveal_flag = "{p["reveal_flag"]}"')
            if p.get("frag"):
                nodes.append(f'memory_on_unlock = ExtResource("frag_{p["frag"]}")')
            nodes.append("")
        elif kind == "fuse":
            nm = f"FuseBox_{room}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("fuse")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            if p.get("done_flag"):
                nodes.append(f'done_flag = "{p["done_flag"]}"')
            if p.get("reveal_flag"):
                nodes.append(f'reveal_flag = "{p["reveal_flag"]}"')
            if p.get("fuses"):
                fs = ", ".join(f'"{f}"' for f in p["fuses"])
                nodes.append(f'required_fuses = Array[String]([{fs}])')
            nodes.append("")
        elif kind == "song":
            nm = f"Song_{room}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("song")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'verb = "{p["verb"]}"')
            if p.get("solution"):
                sol = ", ".join(str(n) for n in p["solution"])
                nodes.append(f'solution = Array[int]([{sol}])')
            if p.get("solve_flag"):
                nodes.append(f'solve_flag = "{p["solve_flag"]}"')
            if p.get("reveal_flag"):
                nodes.append(f'reveal_flag = "{p["reveal_flag"]}"')
            if p.get("frag"):
                nodes.append(f'reward_fragment = ExtResource("frag_{p["frag"]}")')
            nodes.append("")
        elif kind == "item":
            nm = f"Item_{room}_{abs(dx)}_{abs(dy)}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("item")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'verb = "{p["verb"]}"')
            if p.get("sets_flag"):
                nodes.append(f'sets_flag = "{p["sets_flag"]}"')
            if p.get("take_message"):
                msg = p["take_message"].replace('"', '\\"')
                nodes.append(f'take_message = "{msg}"')
            nodes.append("")
        elif kind == "gated":
            nm = f"Gated_{room}_{p['frag']}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("gated")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'fragment = ExtResource("frag_{p["frag"]}")')
            nodes.append(f'verb = "{p["verb"]}"')
            flags = ", ".join(f'"{f}"' for f in p.get("required_flags", []))
            nodes.append(f'required_flags = Array[String]([{flags}])')
            if p.get("locked_message"):
                lm = p["locked_message"].replace('"', '\\"')
                nodes.append(f'locked_message = "{lm}"')
            nodes.append("")
        elif kind == "match":
            nm = f"Match_{room}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("match")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'verb = "{p["verb"]}"')
            nodes.append(f'solve_flag = "{p["solve_flag"]}"')
            if p.get("reward_flag"):
                nodes.append(f'reward_flag = "{p["reward_flag"]}"')
            msg = p["solve_message"].replace('"', '\\"')
            nodes.append(f'solve_message = "{msg}"')
            nodes.append("")
        elif kind == "chair":
            nm = f"Chair_{room}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("chair")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append("")
        elif kind == "paw":
            # FIX v0.9.1: Paw print — animal theme, now with proper texture and z_index
            nm = f"Paw_{room}_{abs(int(dx))}_{abs(int(dy))}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("paw")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'verb = "{p.get("verb", "Paw prints")}"')
            nodes.append(f'title = "{p.get("title", "Paw Prints")}"')
            body = p.get("body", "Small paw prints.").replace('"', '\\"')
            nodes.append(f'body = "{body}"')
            nodes.append("")
        elif kind == "npc":
            def _q(s):  # escape a single string for a .tscn quoted value
                return s.replace('"', '\\"')
            def _arr(seq):  # PackedStringArray literal from a list
                return "PackedStringArray(" + ", ".join('"' + _q(s) + '"' for s in seq) + ")"
            nm = f"NPC_{room}"
            nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("npc")]')
            nodes.append(f"position = Vector2({gx}, {gy})")
            nodes.append(f'speaker = "{p["speaker"]}"')
            nodes.append(f'verb = "{p.get("verb", "Talk")}"')
            if p.get("side"):
                nodes.append(f'portrait_side = "{p["side"]}"')
            nodes.append(f'lines = {_arr(p.get("lines", []))}')
            if p.get("repeat"):
                nodes.append(f'repeat_line = "{_q(p["repeat"])}"')
            if p.get("sets_flag_on_talk"):
                nodes.append(f'sets_flag_on_talk = "{p["sets_flag_on_talk"]}"')
            # Truth-band evolving REPEAT dialogue (optional). First convo = lines.
            if p.get("bands"):
                nodes.append("use_truth_bands = true")
                b = p["bands"]
                if b.get("denial"):     nodes.append(f'lines_denial = {_arr(b["denial"])}')
                if b.get("neutral"):    nodes.append(f'lines_neutral = {_arr(b["neutral"])}')
                if b.get("acceptance"): nodes.append(f'lines_acceptance = {_arr(b["acceptance"])}')
            nodes.append(f'after_action = "{p["after"]}"')
            if p["after"] == "grant_memory":
                nodes.append(f'grant_fragment = ExtResource("frag_{p["frag"]}")')
            elif p["after"] == "launch_cards":
                if p.get("reward_flag"):
                    nodes.append(f'cards_reward_flag = "{p["reward_flag"]}"')
                if p.get("frag"):
                    nodes.append(f'cards_reward_fragment = ExtResource("frag_{p["frag"]}")')
                nodes.append(f'cards_pairs = {p.get("pairs", 4)}')
                if p.get("cards_intro"):
                    nodes.append(f'cards_intro = "{_q(p["cards_intro"])}"')
            col = p.get("color")
            if col:
                nodes.append(f"body_color = Color({col[0]}, {col[1]}, {col[2]}, 1)")
            if p.get("height"):
                nodes.append(f"body_height = {float(p['height'])}")
            if p.get("art_key"):
                nodes.append(f'art_key = "{p["art_key"]}"')
            if p.get("anim_sheet_key"):
                nodes.append(f'anim_sheet_key = "{p["anim_sheet_key"]}"')
            nodes.append("")

    # Obstacles (solid placeholder props). Validated clear of doors + in-bounds.
    content_positions = []  # for obstacle-vs-content overlap check
    for (room, dx, dy, kind, p) in content:
        if kind in ("playerstart",):
            continue
        cxx, cyy, *_ = rooms[room]
        content_positions.append((room, cxx + dx, cyy + dy))
    for (room, dx, dy, w, h, lbl) in obstacles:
        cx, cy, hw, hh, *_ = rooms[room]
        gx, gy = cx + dx, cy + dy
        # UNIFIED: auto-relocate an obstacle that blocks a doorway lane. Try a few
        # candidate offsets (pull toward room centre / shift along the wall) and
        # keep the first that is in-bounds AND clear of every lane.
        if UNIFIED and _rect_hits_lane(gx, gy, w, h, room):
            moved = False
            for (ndx, ndy) in [(dx*0.4, dy*0.4), (dx*0.2, dy*0.2), (0, 0),
                               (dx, -dy), (-dx, dy), (dx*0.5, -dy*0.5),
                               (-dx*0.5, dy*0.5), (0, dy*0.5), (dx*0.5, 0)]:
                ngx, ngy = cx + ndx, cy + ndy
                in_bounds = abs(ndx) + w/2 <= hw - 12 and abs(ndy) + h/2 <= hh - 12
                if in_bounds and _rect_hits_lane(ngx, ngy, w, h, room) is None:
                    dx, dy, gx, gy = ndx, ndy, ngx, ngy
                    moved = True
                    break
            if not moved:
                # last resort: drop it (better no prop than a blocked corridor)
                warnings.append(f"OBSTACLE DROPPED (blocked lane, no free spot): '{lbl}' in {room}")
                continue
        # in-bounds (with margin for its size)
        if abs(dx) + w / 2 > hw - 10 or abs(dy) + h / 2 > hh - 10:
            warnings.append(f"OBSTACLE OUT OF BOUNDS: '{lbl}' in {room} off({dx},{dy}) size({w}x{h})")
        # clear of doors
        for (ddx, ddy) in doors_by_room.get(room, []):
            if ((gx - ddx) ** 2 + (gy - ddy) ** 2) ** 0.5 < OBSTACLE_MIN_DOOR_DIST:
                warnings.append(f"OBSTACLE NEAR DOOR: '{lbl}' in {room} @({gx},{gy}) door({ddx},{ddy})")
        # not overlapping an interactable
        for (croom, cgx, cgy) in content_positions:
            if croom == room and ((gx - cgx) ** 2 + (gy - cgy) ** 2) ** 0.5 < 30:
                warnings.append(f"OBSTACLE OVERLAPS CONTENT: '{lbl}' in {room} @({gx},{gy})")
        nm = f"Obs_{room}_{abs(int(dx))}_{abs(int(dy))}"
        nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("obstacle")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f"box_size = Vector2({w}, {h})")
        nodes.append(f'label_text = "{lbl}"')
        nodes.append("")

    # Markers container
    nodes.append('[node name="Markers" type="Node2D" parent="."]')
    nodes.append("")
    for (mn, mx, my) in markers:
        nodes.append(f'[node name="{mn}" type="Marker2D" parent="Markers"]')
        nodes.append(f"position = Vector2({mx}, {my})")
        nodes.append("")

    # Player + HUD
    nodes.append('[node name="Player" parent="." instance=ExtResource("player")]')
    nodes.append(f"position = Vector2({player_start[0]}, {player_start[1]})")
    nodes.append("")
    nodes.append('[node name="HUD" parent="." instance=ExtResource("hud")]')
    nodes.append("")

    load_steps = len(ext_lines) + len(sub_id) + 1
    header = f"[gd_scene load_steps={load_steps} format=3]"
    doc = header + "\n\n" + "\n".join(ext_lines) + "\n\n" + "\n".join(sub_lines) + "\n\n" + "\n".join(nodes)

    # --- validate NO two rooms overlap (except same-group big-room siblings,
    #     which are allowed to touch exactly on shared edges) -----------------
    def _bounds(r):
        cx, cy, hw, hh, *_ = rooms[r]
        return (cx - hw, cx + hw, cy - hh, cy + hh)
    _rnames = list(rooms)
    for _i in range(len(_rnames)):
        for _j in range(_i + 1, len(_rnames)):
            _a, _b = _rnames[_i], _rnames[_j]
            if room_group.get(_a) and room_group.get(_a) == room_group.get(_b):
                continue  # siblings may share an edge (they merge on purpose)
            ax0, ax1, ay0, ay1 = _bounds(_a)
            bx0, bx1, by0, by1 = _bounds(_b)
            _ox = min(ax1, bx1) - max(ax0, bx0)
            _oy = min(ay1, by1) - max(ay0, by0)
            if _ox > 1 and _oy > 1:  # >1px overlap = real collision (edge-touch ok)
                warnings.append(f"ROOMS OVERLAP: {_a} x {_b} (overlap {_ox}x{_oy}px)")

    # --- validate REACHABILITY: every room must be reachable from Unit7 given
    #     the flags the player can actually earn (fuses->power, chair->office key).
    #     Big-room sibling cells merge (no door) so we add that adjacency here.
    from collections import defaultdict as _dd
    _adj = _dd(list)
    for _c in connections:
        _a, _ea, _b = _c[0], _c[1], _c[2]
        _lk = _c[3] if len(_c) > 3 else None
        _adj[_a].append((_b, _lk)); _adj[_b].append((_a, _lk))
    for _g, _bd in big_rooms.items():
        _hw, _hh = _bd["cell"]; _cells = _bd["cells"]
        for _n1, (_x1, _y1) in _cells.items():
            for _n2, (_x2, _y2) in _cells.items():
                if _n1 >= _n2:
                    continue
                if (abs(_x1 - _x2) == 2 * _hw and _y1 == _y2) or \
                   (abs(_y1 - _y2) == 2 * _hh and _x1 == _x2):
                    _adj[_n1].append((_n2, None)); _adj[_n2].append((_n1, None))
    # Flags the player can obtain during a normal Act 1 run.
    _earnable = {"power_restored", "has_office_key"}
    _seen = {"Unit7"}; _stack = ["Unit7"]
    while _stack:
        _n = _stack.pop()
        for (_m, _lock) in _adj[_n]:
            if _lock and _lock != "" and _lock not in _earnable:
                continue  # permanently locked (e.g. has_master_key)
            if _m not in _seen:
                _seen.add(_m); _stack.append(_m)
    # Rooms intentionally behind has_master_key are allowed to be unreachable.
    _intentional = set()
    for _c in connections:
        if len(_c) > 3 and _c[3] == LOCK_MASTER:
            _intentional.add(_c[2])
    for _r in rooms:
        if _r not in _seen and _r not in _intentional:
            warnings.append(f"UNREACHABLE ROOM: {_r} (cannot be reached from Unit7)")

    # --- validate markers inside their target rooms --------------------------
    def marker_room(mn):
        # m_<A>_from_<B> lives in room A
        return mn.split("_")[1]
    for (mn, mx, my) in markers:
        r = marker_room(mn)
        cx, cy, hw, hh, *_ = rooms[r]
        if not (cx - hw <= mx <= cx + hw and cy - hh <= my <= cy + hh):
            warnings.append(f"MARKER OUT OF ROOM: {mn} @({mx},{my}) not in {r}")

    open(OUT, "w").write(doc)
    print(f"Wrote {OUT}  (load_steps={load_steps}, rooms={len(rooms)}, "
          f"connections={len(connections)}, content={len(content)})")
    if warnings:
        print("\n!!! VALIDATION WARNINGS:")
        for w in warnings:
            print("  -", w)
    else:
        print("VALIDATION: all clean (doors in rooms, markers in rooms, content clear of doors)")


if __name__ == "__main__":
    gen()
