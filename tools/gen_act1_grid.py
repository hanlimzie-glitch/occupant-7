#!/usr/bin/env python3
"""Act 1 — GRID WORLD generator (clean rewrite, Model B done right).

Rooms live on an explicit GRID. Neighbours SHARE a wall; a connection = a GAP in
that shared wall (a doorway) — NO bridging corridors, so geometry can never
produce stray walls. Locked connections get a DoorLeaf across the gap.

Content & obstacles are reused from gen_act1's data (positions are relative to a
room's centre, so they follow automatically). Big-room cells are MERGED into one
room each (Gallery/Atrium/Ward) to keep the grid clean.

Emits scenes/levels/Act1.tscn. Camera limited to the world bounds.
"""
import os, sys, importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "scenes/levels/Act1.tscn")

# import the data module (rooms/content/obstacles/big_rooms/FRAG_PATHS/EXT)
os.environ["GEN_TELEPORT"] = "1"   # avoid unified side effects while importing
spec = importlib.util.spec_from_file_location("gen_act1", os.path.join(HERE, "gen_act1.py"))
A = importlib.util.module_from_spec(spec); spec.loader.exec_module(A)

WALL_T = 6
DOOR_HALF = 30          # half-width of a doorway gap / corridor width
CELL_W, CELL_H = 560, 480   # grid cell pitch (big -> long corridors between rooms)
# Rooms are smaller than the cell; the leftover space becomes a real CORRIDOR
# connecting adjacent rooms (straight & aligned, guaranteed by the grid).
ROOM_HW, ROOM_HH = 155, 130

# --- explicit grid (verified: no dupes, all connections adjacent) ------------
GRID = {
 "Unit7":(0,0),"HallW":(1,0),"HallC":(2,0),"Unit5":(3,0),"Gallery":(4,0),
 "Ward":(0,-1),"Unit4":(1,-1),"HallN":(2,-1),"RecRoom":(3,-1),"Unit9":(4,-1),
 "Unit3":(1,-2),"Unit6":(2,-2),"Unit8":(3,-2),
 "Closet":(0,1),"Bathroom":(1,1),"HallS":(2,1),"Laundry":(3,1),
 "Stairwell":(2,2),"RoofAcc":(3,2),
 "Storage":(1,3),"Lobby":(2,3),"Office":(3,3),"Records":(4,3),
 "Boiler":(2,4),"Atrium":(2,5),
}
# connections: (A, B, lock_flag_or_None, locked_message)
LM_MASTER = "This door is sealed. The manager's master key is long gone."
CON=[
 ("Unit7","HallW",None,""),("HallW","HallC",None,""),("HallC","Unit5",None,""),
 ("Unit5","Gallery",None,""),
 ("HallW","Unit4",None,""),("Unit4","Unit3","has_master_key",LM_MASTER),
 ("Unit4","Ward",None,""),
 ("HallC","HallN",None,""),("HallN","Unit6",None,""),("HallN","RecRoom",None,""),
 ("RecRoom","Unit8",None,""),
 ("Gallery","Unit9","has_master_key",LM_MASTER),
 ("HallC","HallS",None,""),("HallS","Bathroom",None,""),("Bathroom","Closet",None,""),
 ("HallS","Laundry",None,""),("HallS","Stairwell",None,""),
 ("Stairwell","RoofAcc","has_master_key",LM_MASTER),
 ("Stairwell","Lobby","power_restored","The stairwell is dark. No power to the door."),
 ("Lobby","Storage",None,""),("Lobby","Office","has_office_key","Locked. You need the manager's keys."),
 ("Lobby","Boiler",None,""),("Office","Records","has_master_key",LM_MASTER),
 ("Boiler","Atrium",None,""),
]

# merge map: big-room cell -> merged room name
MERGE = {cn: grp for grp, gd in A.big_rooms.items() for cn in gd["cells"]}
def M(n): return MERGE.get(n, n)

# label + color per merged room (take from the labeled cell / first cell)
def room_meta(name):
    # find a source room in A.rooms that maps to this name and has a label
    label, col = "", A.C_UNIT
    for rn, (cx, cy, hw, hh, lbl, c) in A.rooms.items():
        if M(rn) == name:
            col = c
            if lbl:
                label = lbl
    if label == "":
        label = name.upper()
    return label, col

def cell_center(name):
    gx, gy = GRID[name]
    return gx * CELL_W, gy * CELL_H

def edge_between(a, b):
    """Return edge on A facing B ('N'/'S'/'E'/'W')."""
    ax, ay = GRID[a]; bx, by = GRID[b]
    if bx == ax + 1: return "E"
    if bx == ax - 1: return "W"
    if by == ay + 1: return "S"
    if by == ay - 1: return "N"
    return None


def gen():
    warnings = []
    # openings[room][edge] = True (a doorway gap on that edge, centered)
    openings = {}
    leaf_doors = []   # (gx, gy, horizontal?, lock, msg)
    for (a, b, lock, msg) in CON:
        e = edge_between(a, b)
        if e is None:
            warnings.append(f"NON-ADJ CONNECTION {a}-{b}"); continue
        openings.setdefault(a, {})[e] = True
        openings.setdefault(b, {})[A_OPP(e)] = True
        # door leaf sits on the shared wall midpoint
        ax, ay = cell_center(a)
        if e in ("E", "W"):
            gx = ax + (ROOM_HW if e == "E" else -ROOM_HW)
            # midpoint between the two room walls = cell boundary
            gx = (cell_center(a)[0] + cell_center(b)[0]) / 2
            gy = ay
            if lock: leaf_doors.append((gx, gy, False, lock, msg))  # vertical gap -> horizontal leaf
        else:
            gx = ax
            gy = (cell_center(a)[1] + cell_center(b)[1]) / 2
            if lock: leaf_doors.append((gx, gy, True, lock, msg))

    # ---- ext resources (reuse A.EXT + frag paths) --------------------------
    ext_lines, ext_id = [], {}
    def add_ext(key, typ, path):
        if key not in ext_id:
            ext_id[key] = key
            ext_lines.append(f'[ext_resource type="{typ}" path="{path}" id="{key}"]')
        return key
    for k, (t, p) in A.EXT.items():
        add_ext(k, t, p)
    add_ext("doorleaf", "PackedScene", "res://scenes/levels/DoorLeaf.tscn")
    for fid, path in A.FRAG_PATHS.items():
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
    # world bounds for camera
    xs = [cell_center(n)[0] for n in GRID]; ys = [cell_center(n)[1] for n in GRID]
    minx, maxx = min(xs) - ROOM_HW - 40, max(xs) + ROOM_HW + 40
    miny, maxy = min(ys) - ROOM_HH - 40, max(ys) + ROOM_HH + 40

    nodes.append('[node name="Act1" type="Node2D"]')
    nodes.append('script = ExtResource("level")')
    nodes.append('respawn_point = NodePath("Bed")')
    nodes.append('darkness_path = NodePath("Darkness")')
    nodes.append("camera_limit_enabled = true")
    nodes.append(f"camera_limits = Rect2({minx}, {miny}, {maxx-minx}, {maxy-miny})")
    nodes.append("")
    nodes.append('[node name="Darkness" type="CanvasModulate" parent="."]')
    nodes.append("color = Color(0.16, 0.17, 0.2, 1)")
    nodes.append("")
    nodes.append('[node name="Director" type="Node" parent="."]')
    nodes.append('script = ExtResource("director")')
    nodes.append("")

    # ---- rooms: floor + walls with doorway gaps ----------------------------
    for name in GRID:
        cx, cy = cell_center(name)
        label, col = room_meta(name)
        hw, hh = ROOM_HW, ROOM_HH
        nodes.append(f'[node name="{name}" type="Node2D" parent="."]')
        nodes.append(f"position = Vector2({cx}, {cy})")
        nodes.append("")
        nodes.append(f'[node name="Floor" type="Polygon2D" parent="{name}"]')
        nodes.append(f"color = Color({col[0]}, {col[1]}, {col[2]}, 1)")
        ix, iy = hw - 2, hh - 2
        nodes.append(f"polygon = PackedVector2Array({-ix}, {-iy}, {ix}, {-iy}, {ix}, {iy}, {-ix}, {iy})")
        nodes.append("")
        nodes.append(f'[node name="Walls" type="StaticBody2D" parent="{name}"]')
        nodes.append("collision_layer = 1")
        nodes.append("collision_mask = 0")
        nodes.append("")
        oe = openings.get(name, {})
        # each edge: full wall, or two stubs around a centered gap
        for edge in ("N", "S", "E", "W"):
            _emit_edge(nodes, name, edge, hw, hh, oe.get(edge, False), add_rect)
        if label:
            nodes.append(f'[node name="Label" type="Label" parent="{name}"]')
            nodes.append(f"offset_left = {-hw + 6}.0")
            nodes.append(f"offset_top = {-hh + 4}.0")
            nodes.append(f"offset_right = {-hw + 120}.0")
            nodes.append(f"offset_bottom = {-hh + 16}.0")
            nodes.append("theme_override_font_sizes/font_size = 7")
            nodes.append("theme_override_colors/font_color = Color(0.4, 0.42, 0.46, 1)")
            nodes.append(f'text = "{label}"')
            nodes.append("")

    # ---- corridors: fill the gap between adjacent rooms with a real passage --
    # Rooms are smaller than the cell, so there's space between them. Draw a
    # straight corridor (floor + two side walls) from room A's wall to room B's
    # wall at the shared centre line. Guaranteed straight because grid-aligned.
    nodes.append('[node name="Corridors" type="Node2D" parent="."]')
    nodes.append("")
    nodes.append('[node name="CorWalls" type="StaticBody2D" parent="Corridors"]')
    nodes.append("collision_layer = 1")
    nodes.append("collision_mask = 0")
    nodes.append("")
    _ci = [0]
    def _corr_wall(gx, gy, w, h):
        rid = add_rect(w, h)
        i = _ci[0]; _ci[0] += 1
        nodes.append(f'[node name="CW{i}" type="CollisionShape2D" parent="Corridors/CorWalls"]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f'shape = SubResource("{rid}")')
        nodes.append("")
        nodes.append(f'[node name="CW{i}V" type="Polygon2D" parent="Corridors"]')
        nodes.append("color = Color(0.26, 0.28, 0.32, 1)")
        nodes.append(f"position = Vector2({gx}, {gy})")
        hvw, hvh = w/2.0, h/2.0
        nodes.append(f"polygon = PackedVector2Array({-hvw}, {-hvh}, {hvw}, {-hvh}, {hvw}, {hvh}, {-hvw}, {hvh})")
        nodes.append("")
    def _corr_floor(gx, gy, w, h):
        i = _ci[0]
        nodes.append(f'[node name="CF{i}" type="Polygon2D" parent="Corridors"]')
        nodes.append("color = Color(0.12, 0.13, 0.15, 1)")
        nodes.append(f"position = Vector2({gx}, {gy})")
        hvw, hvh = w/2.0, h/2.0
        nodes.append(f"polygon = PackedVector2Array({-hvw}, {-hvh}, {hvw}, {-hvh}, {hvw}, {hvh}, {-hvw}, {hvh})")
        nodes.append("")
    for (a, b, lock, msg) in CON:
        e = edge_between(a, b)
        if e is None: continue
        ax, ay = cell_center(a); bx, by = cell_center(b)
        if e in ("E", "W"):
            x0 = ax + ROOM_HW if e == "E" else ax - ROOM_HW
            x1 = bx - ROOM_HW if e == "E" else bx + ROOM_HW
            cx0, cx1 = sorted([x0, x1]); w = cx1 - cx0; midx = (cx0 + cx1) / 2
            _corr_floor(midx, ay, w, DOOR_HALF*2)
            _corr_wall(midx, ay - DOOR_HALF, w, WALL_T)   # top wall
            _corr_wall(midx, ay + DOOR_HALF, w, WALL_T)   # bottom wall
        else:
            y0 = ay + ROOM_HH if e == "S" else ay - ROOM_HH
            y1 = by - ROOM_HH if e == "S" else by + ROOM_HH
            cy0, cy1 = sorted([y0, y1]); h = cy1 - cy0; midy = (cy0 + cy1) / 2
            _corr_floor(ax, midy, DOOR_HALF*2, h)
            _corr_wall(ax - DOOR_HALF, midy, WALL_T, h)   # left wall
            _corr_wall(ax + DOOR_HALF, midy, WALL_T, h)   # right wall

    # ---- door leaves -------------------------------------------------------
    for di, (gx, gy, horiz, lock, msg) in enumerate(leaf_doors):
        nodes.append(f'[node name="Leaf{di}" parent="." instance=ExtResource("doorleaf")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        if horiz:
            nodes.append(f"leaf_size = Vector2({DOOR_HALF*2}, {WALL_T+2})")
        else:
            nodes.append(f"leaf_size = Vector2({WALL_T+2}, {DOOR_HALF*2})")
        nodes.append(f'required_flag = "{lock}"')
        esc = msg.replace('"', '\\"')
        nodes.append(f'locked_message = "{esc}"')
        nodes.append("")

    # ---- content + obstacles (reuse emitter from gen_act1) ------------------
    player_start = _emit_content_and_obstacles(nodes, add_rect, warnings, openings)

    # ---- player + HUD ------------------------------------------------------
    nodes.append('[node name="Player" parent="." instance=ExtResource("player")]')
    nodes.append(f"position = Vector2({player_start[0]}, {player_start[1]})")
    nodes.append("")
    nodes.append('[node name="HUD" parent="." instance=ExtResource("hud")]')
    nodes.append("")

    load_steps = len(ext_lines) + len(sub_id) + 1
    doc = f"[gd_scene load_steps={load_steps} format=3]\n\n" + "\n".join(ext_lines) + "\n\n" + "\n".join(sub_lines) + "\n\n" + "\n".join(nodes)
    open(OUT, "w").write(doc)
    print(f"Wrote {OUT} (load_steps={load_steps}, rooms={len(GRID)}, connections={len(CON)})")
    if warnings:
        print("!!! WARNINGS:")
        for w in warnings: print("  -", w)
    else:
        print("VALIDATION: clean")


def A_OPP(e): return {"N":"S","S":"N","E":"W","W":"E"}[e]


def _emit_edge(nodes, name, edge, hw, hh, has_gap, add_rect):
    """Emit collision + visual for one edge, split around a centered doorway gap."""
    def piece(wn, x, y, w, h):
        rid = add_rect(w, h)
        nodes.append(f'[node name="{wn}" type="CollisionShape2D" parent="{name}/Walls"]')
        nodes.append(f"position = Vector2({x}, {y})")
        nodes.append(f'shape = SubResource("{rid}")')
        nodes.append("")
        nodes.append(f'[node name="{wn}V" type="Polygon2D" parent="{name}"]')
        nodes.append("color = Color(0.26, 0.28, 0.32, 1)")
        nodes.append(f"position = Vector2({x}, {y})")
        hvw, hvh = w/2.0, h/2.0
        nodes.append(f"polygon = PackedVector2Array({-hvw}, {-hvh}, {hvw}, {-hvh}, {hvw}, {hvh}, {-hvw}, {hvh})")
        nodes.append("")
    if edge in ("N", "S"):
        wy = -hh if edge == "N" else hh
        full = 2*hw + WALL_T
        if not has_gap:
            piece(f"W{edge}", 0, wy, full, WALL_T)
        else:
            seg = (full/2) - DOOR_HALF
            off = DOOR_HALF + seg/2
            piece(f"W{edge}a", -off, wy, seg, WALL_T)
            piece(f"W{edge}b",  off, wy, seg, WALL_T)
    else:
        wx = -hw if edge == "W" else hw
        full = 2*hh + WALL_T
        if not has_gap:
            piece(f"W{edge}", wx, 0, WALL_T, full)
        else:
            seg = (full/2) - DOOR_HALF
            off = DOOR_HALF + seg/2
            piece(f"W{edge}a", wx, -off, WALL_T, seg)
            piece(f"W{edge}b", wx,  off, WALL_T, seg)


def _room_lanes(name, openings):
    """keep-clear rects at each doorway, extending into the room."""
    lanes = []
    LANE = 70
    cx, cy = cell_center(name)
    hw, hh = ROOM_HW, ROOM_HH
    for edge in openings.get(name, {}):
        if edge == "N": lanes.append((cx-DOOR_HALF, cx+DOOR_HALF, cy-hh, cy-hh+LANE))
        elif edge == "S": lanes.append((cx-DOOR_HALF, cx+DOOR_HALF, cy+hh-LANE, cy+hh))
        elif edge == "W": lanes.append((cx-hw, cx-hw+LANE, cy-DOOR_HALF, cy+DOOR_HALF))
        elif edge == "E": lanes.append((cx+hw-LANE, cx+hw, cy-DOOR_HALF, cy+DOOR_HALF))
    return lanes


def _hits_lane(gx, gy, w, h, name, openings):
    for (lx0, lx1, ly0, ly1) in _room_lanes(name, openings):
        if gx+w/2 > lx0 and gx-w/2 < lx1 and gy+h/2 > ly0 and gy-h/2 < ly1:
            return True
    return False


def _emit_content_and_obstacles(nodes, add_rect, warnings, openings):
    """Reuse gen_act1's per-kind emitter code by calling its logic inline.

    We remap each content/obstacle's room to its merged room + recompute global
    position from the NEW cell centre, keeping the original dx,dy offset.
    """
    player_start = (0, 0)
    # --- content ---
    # auto-relocate items out of doorway lanes first
    content = [list(e) for e in A.content]
    for it in content:
        room, dx, dy, kind = it[0], it[1], it[2], it[3]
        rn = M(room)
        if rn not in GRID or kind in ("playerstart",):
            continue
        cx, cy = cell_center(rn)
        if not _hits_lane(cx+dx, cy+dy, 16, 16, rn, openings):
            continue
        for (ndx, ndy) in [(dx*0.5,dy*0.5),(-dx*0.5,dy),(dx,-dy),(-dx,-dy),(0,-dy),(0,dy),(-dx,0),(dx,0),(dx*0.4,-dy*0.4)]:
            if abs(ndx) <= ROOM_HW-18 and abs(ndy) <= ROOM_HH-18 and not _hits_lane(cx+ndx,cy+ndy,16,16,rn,openings):
                it[1], it[2] = ndx, ndy; break

    frag = lambda f: f'frag_{f}'
    for (room, dx, dy, kind, p) in content:
        rn = M(room)
        if rn not in GRID:
            warnings.append(f"content room {room}->{rn} not in grid"); continue
        cx, cy = cell_center(rn)
        gx, gy = cx + dx, cy + dy
        # clamp inside room
        gx = max(cx-ROOM_HW+10, min(cx+ROOM_HW-10, gx))
        gy = max(cy-ROOM_HH+10, min(cy+ROOM_HH-10, gy))
        _emit_one(nodes, rn, gx, gy, kind, p)
        if kind == "playerstart":
            player_start = (gx, gy)
    # find player start explicitly
    for (room, dx, dy, kind, p) in content:
        if kind == "playerstart":
            cx, cy = cell_center(M(room)); player_start = (cx+dx, cy+dy)

    # --- obstacles (auto-nudge out of lanes; drop if impossible) ---
    for (room, dx, dy, w, h, lbl) in A.obstacles:
        rn = M(room)
        if rn not in GRID: continue
        cx, cy = cell_center(rn)
        # Offsets came from the OLD bigger rooms; if it no longer fits the room,
        # pull it inside bounds first (skip if hopeless).
        if abs(dx)+w/2 > ROOM_HW-14 or abs(dy)+h/2 > ROOM_HH-14:
            dx = max(-(ROOM_HW-14-w/2), min(ROOM_HW-14-w/2, dx))
            dy = max(-(ROOM_HH-14-h/2), min(ROOM_HH-14-h/2, dy))
        gx, gy = cx+dx, cy+dy
        if _hits_lane(gx, gy, w, h, rn, openings):
            placed = False
            for (ndx,ndy) in [(dx*0.4,dy*0.4),(0,0),(dx,-dy),(-dx,dy),(dx*0.5,-dy*0.5),(-dx*0.5,dy*0.5),(0,dy*0.5),(dx*0.5,0),(-dx*0.5,0)]:
                if abs(ndx)+w/2 <= ROOM_HW-12 and abs(ndy)+h/2 <= ROOM_HH-12 and not _hits_lane(cx+ndx,cy+ndy,w,h,rn,openings):
                    dx,dy,gx,gy = ndx,ndy,cx+ndx,cy+ndy; placed=True; break
            if not placed:
                continue  # drop
        nm = f"Obs_{rn}_{abs(int(dx))}_{abs(int(dy))}"
        nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("obstacle")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f"box_size = Vector2({w}, {h})")
        nodes.append(f'label_text = "{lbl}"')
        nodes.append("")
    return player_start


def _emit_one(nodes, room, gx, gy, kind, p):
    """Emit a single content node. Mirrors gen_act1's kinds (verbatim fields)."""
    def esc(s): return s.replace('"', '\\"')
    def arr(seq): return "PackedStringArray(" + ", ".join('"'+esc(s)+'"' for s in seq) + ")"
    if kind == "playerstart":
        return
    if kind == "bed":
        nodes.append('[node name="Bed" parent="." instance=ExtResource("bed")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f'advance_flag = "{p["advance_flag"]}"')
        nodes.append(f'next_scene = "{p["next_scene"]}"'); nodes.append(""); return
    if kind == "memory":
        nodes.append(f'[node name="Mem_{room}_{p["frag"]}" parent="." instance=ExtResource("memory")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f'fragment = ExtResource("frag_{p["frag"]}")')
        nodes.append(f'verb = "{p["verb"]}"'); nodes.append(""); return
    if kind == "read":
        nodes.append(f'[node name="Read_{room}_{abs(int(gx))%1000}_{abs(int(gy))%1000}" parent="." instance=ExtResource("read")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f'verb = "{p["verb"]}"'); nodes.append(f'title = "{p["title"]}"')
        nodes.append(f'body = "{esc(p["body"])}"')
        if p.get("clue_id"):
            nodes.append(f'grants_clue_id = "{p["clue_id"]}"'); nodes.append(f'grants_clue_value = "{p.get("clue_val","")}"')
        nodes.append(""); return
    if kind == "battery":
        nodes.append(f'[node name="Battery_{room}_{abs(int(gx))%1000}_{abs(int(gy))%1000}" parent="." instance=ExtResource("battery")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(""); return
    if kind == "hide":
        nodes.append(f'[node name="Hide_{room}_{abs(int(gx))%1000}_{abs(int(gy))%1000}" parent="." instance=ExtResource("hide")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(""); return
    if kind == "tenant":
        nodes.append(f'[node name="Tenant_{room}_{abs(int(gx))%1000}" parent="." instance=ExtResource("tenant")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(""); return
    if kind == "chair":
        nodes.append(f'[node name="Chair_{room}" parent="." instance=ExtResource("chair")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(""); return
    if kind == "safe":
        nm = p.get("node_name", f"Safe_{room}")
        nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("lock")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(f'verb = "{p["verb"]}"')
        if p.get("code"): nodes.append(f'code = "{p["code"]}"')
        if p.get("code_from_clues"):
            nodes.append('code_from_clues = Array[String]([' + ", ".join(f'"{c}"' for c in p["code_from_clues"]) + '])')
        nodes.append(f'hint = "{p["hint"]}"')
        if p.get("open_flag"): nodes.append(f'open_flag = "{p["open_flag"]}"')
        if p.get("reveal_flag"): nodes.append(f'reveal_flag = "{p["reveal_flag"]}"')
        if p.get("frag"): nodes.append(f'memory_on_unlock = ExtResource("frag_{p["frag"]}")')
        nodes.append(""); return
    if kind == "fuse":
        nodes.append(f'[node name="FuseBox_{room}" parent="." instance=ExtResource("fuse")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        if p.get("done_flag"): nodes.append(f'done_flag = "{p["done_flag"]}"')
        if p.get("reveal_flag"): nodes.append(f'reveal_flag = "{p["reveal_flag"]}"')
        if p.get("fuses"): nodes.append('required_fuses = Array[String]([' + ", ".join(f'"{f}"' for f in p["fuses"]) + '])')
        nodes.append(""); return
    if kind == "song":
        nodes.append(f'[node name="Song_{room}" parent="." instance=ExtResource("song")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(f'verb = "{p["verb"]}"')
        if p.get("solution"): nodes.append('solution = Array[int]([' + ", ".join(str(n) for n in p["solution"]) + '])')
        if p.get("solve_flag"): nodes.append(f'solve_flag = "{p["solve_flag"]}"')
        if p.get("reveal_flag"): nodes.append(f'reveal_flag = "{p["reveal_flag"]}"')
        if p.get("frag"): nodes.append(f'reward_fragment = ExtResource("frag_{p["frag"]}")')
        nodes.append(""); return
    if kind == "item":
        nodes.append(f'[node name="Item_{room}_{abs(int(gx))%1000}_{abs(int(gy))%1000}" parent="." instance=ExtResource("item")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(f'verb = "{p["verb"]}"')
        if p.get("sets_flag"): nodes.append(f'sets_flag = "{p["sets_flag"]}"')
        if p.get("take_message"): nodes.append(f'take_message = "{esc(p["take_message"])}"')
        nodes.append(""); return
    if kind == "gated":
        nodes.append(f'[node name="Gated_{room}_{p["frag"]}" parent="." instance=ExtResource("gated")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f'fragment = ExtResource("frag_{p["frag"]}")'); nodes.append(f'verb = "{p["verb"]}"')
        nodes.append('required_flags = Array[String]([' + ", ".join(f'"{f}"' for f in p.get("required_flags", [])) + '])')
        if p.get("locked_message"): nodes.append(f'locked_message = "{esc(p["locked_message"])}"')
        nodes.append(""); return
    if kind == "match":
        nodes.append(f'[node name="Match_{room}" parent="." instance=ExtResource("match")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(f'verb = "{p["verb"]}"')
        nodes.append(f'solve_flag = "{p["solve_flag"]}"')
        if p.get("reward_flag"): nodes.append(f'reward_flag = "{p["reward_flag"]}"')
        nodes.append(f'solve_message = "{esc(p["solve_message"])}"'); nodes.append(""); return
    if kind == "npc":
        nodes.append(f'[node name="NPC_{room}" parent="." instance=ExtResource("npc")]')
        nodes.append(f"position = Vector2({gx}, {gy})")
        nodes.append(f'speaker = "{p["speaker"]}"'); nodes.append(f'verb = "{p.get("verb","Talk")}"')
        if p.get("side"): nodes.append(f'portrait_side = "{p["side"]}"')
        nodes.append(f'lines = {arr(p.get("lines", []))}')
        if p.get("repeat"): nodes.append(f'repeat_line = "{esc(p["repeat"])}"')
        if p.get("sets_flag_on_talk"): nodes.append(f'sets_flag_on_talk = "{p["sets_flag_on_talk"]}"')
        if p.get("bands"):
            nodes.append("use_truth_bands = true"); b = p["bands"]
            if b.get("denial"): nodes.append(f'lines_denial = {arr(b["denial"])}')
            if b.get("neutral"): nodes.append(f'lines_neutral = {arr(b["neutral"])}')
            if b.get("acceptance"): nodes.append(f'lines_acceptance = {arr(b["acceptance"])}')
        nodes.append(f'after_action = "{p["after"]}"')
        if p["after"] == "grant_memory":
            nodes.append(f'grant_fragment = ExtResource("frag_{p["frag"]}")')
        elif p["after"] == "launch_cards":
            if p.get("reward_flag"): nodes.append(f'cards_reward_flag = "{p["reward_flag"]}"')
            if p.get("frag"): nodes.append(f'cards_reward_fragment = ExtResource("frag_{p["frag"]}")')
            nodes.append(f'cards_pairs = {p.get("pairs",4)}')
            if p.get("cards_intro"): nodes.append(f'cards_intro = "{esc(p["cards_intro"])}"')
        col = p.get("color")
        if col: nodes.append(f"body_color = Color({col[0]}, {col[1]}, {col[2]}, 1)")
        if p.get("height"): nodes.append(f"body_height = {float(p['height'])}")
        if p.get("art_key"): nodes.append(f'art_key = "{p["art_key"]}"')
        if p.get("anim_sheet_key"): nodes.append(f'anim_sheet_key = "{p["anim_sheet_key"]}"')
        nodes.append(""); return


if __name__ == "__main__":
    gen()
