#!/usr/bin/env python3
"""Act 1 — APARTMENT layout generator (Model B, final).

Concept: long HALLWAYS are the backbone; rooms (units) attach flush to a hallway
wall and connect via a DOOR (a gap in the shared wall). Some hallway wall spots
have FAKE doors (locked leaves with nothing behind them) for the labyrinth feel.
Real locked doors (office/master) use DoorLeaf too.

Verified layout: 3 stacked hallway "floors" + stairs at the ends, 25 rooms, no
overlaps, all reachable. Content/obstacles reused from gen_act1 data (offsets are
relative to room centre). Camera limited to world bounds.

Emits scenes/levels/Act1.tscn.
"""
import os, importlib.util

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "scenes/levels/Act1.tscn")
os.environ["GEN_TELEPORT"] = "1"
spec = importlib.util.spec_from_file_location("gen_act1", os.path.join(HERE, "gen_act1.py"))
A = importlib.util.module_from_spec(spec); spec.loader.exec_module(A)

HT = 42                 # hallway half-thickness
UHW, UHH = 150, 120     # unit half-size
SLOT = 340              # spacing between units along a hall
FLOOR_GAP = 620
DOOR_HALF = 30
WALL_T = 6

rects = {}              # name -> (cx,cy,hw,hh)
is_hall = set()
def add(n, cx, cy, hw, hh, hall=False):
    rects[n] = (cx, cy, hw, hh)
    if hall: is_hall.add(n)

def floor_hall(name, cx, cy, hw): add(name, cx, cy, hw, HT, hall=True)
def units(hall, side, names):
    px, py, phw, phh = rects[hall]; n = len(names)
    out = []
    for i, nm in enumerate(names):
        x = px + (i-(n-1)/2)*SLOT
        cy = py - phh - UHH if side == "N" else py + phh + UHH
        add(nm, x, cy, UHW, UHH)
        out.append(nm)
    return out
def vlink(name, x, ytop, ybot):
    top = ytop + HT; bot = ybot - HT; cy = (top+bot)/2; L = (bot-top)/2
    add(name, x, cy, HT, L, hall=True)

# ---- geometry (validated in tools/_layout_try.py) ---------------------------
floor_hall("H2", 0, 0, 620)
units("H2", "N", ["Unit7", "Unit6", "Unit5", "Unit4"])
units("H2", "S", ["Unit8", "Unit3", "Ward", "Gallery"])
floor_hall("H1", 0, FLOOR_GAP, 620)
units("H1", "N", ["Unit9", "RecRoom", "Bathroom", "Laundry"])
units("H1", "S", ["Closet", "Storage", "Records", "RoofAcc"])
floor_hall("HG", 0, 2*FLOOR_GAP, 620)
units("HG", "N", ["Stairwell", "Lobby"])
units("HG", "S", ["Office", "Boiler", "Atrium"])
vlink("StairA",  820, 0, FLOOR_GAP)
vlink("StairB", -820, FLOOR_GAP, 2*FLOOR_GAP)
add("SpurA", (620+820)/2, 0, (820-620)/2, HT, hall=True)
add("SpurA1", (620+820)/2, FLOOR_GAP, (820-620)/2, HT, hall=True)
add("SpurB", -(620+820)/2, FLOOR_GAP, (820-620)/2, HT, hall=True)
add("SpurB1", -(620+820)/2, 2*FLOOR_GAP, (820-620)/2, HT, hall=True)

# ---- content room remap: old HallC/N/S content -> new hallways --------------
CONTENT_HALL_MAP = {"HallC": "H2", "HallN": "H2", "HallS": "H1", "HallW": "H2"}
# merged big-room cells -> single room
MERGE = {cn: grp for grp, gd in A.big_rooms.items() for cn in gd["cells"]}
def MAP(n):
    n = MERGE.get(n, n)
    return CONTENT_HALL_MAP.get(n, n)

# ---- doors: real (gap) between touching room/hall; fake (locked leaf) --------
def E(r): cx, cy, hw, hh = r; return cx-hw, cx+hw, cy-hh, cy+hh
def adjacency():
    names = list(rects); adj = []
    for i in range(len(names)):
        for j in range(i+1, len(names)):
            a, b = names[i], names[j]
            ax0,ax1,ay0,ay1 = E(rects[a]); bx0,bx1,by0,by1 = E(rects[b])
            ox = min(ax1,bx1)-max(ax0,bx0); oy = min(ay1,by1)-max(ay0,by0)
            if abs(ox) < 10 and oy > 40:      # vertical shared wall (left/right)
                x = (max(ax0,bx0)+min(ax1,bx1))/2
                y = (max(ay0,by0)+min(ay1,by1))/2
                adj.append((a, b, "V", x, y))
            elif abs(oy) < 10 and ox > 40:    # horizontal shared wall (top/bot)
                x = (max(ax0,bx0)+min(ax1,bx1))/2
                y = (max(ay0,by0)+min(ay1,by1))/2
                adj.append((a, b, "H", x, y))
    return adj

# locks per room (the room that is gated)
LOCKS = {
 "Office": "has_office_key",
 "Unit3": "has_master_key", "Unit9": "has_master_key",
 "RoofAcc": "has_master_key", "Records": "has_master_key",
}
POWER_ROOM = "Lobby"   # Lobby reached from Stairwell needs power

def room_meta(name):
    label, col = "", A.C_UNIT
    for rn, (cx, cy, hw, hh, lbl, c) in A.rooms.items():
        if MERGE.get(rn, rn) == name:
            col = c
            if lbl: label = lbl
    if name in is_hall: label = ""
    if label == "" and name not in is_hall: label = name.upper()
    return label, col


# reuse the per-kind content emitter from the grid generator (DRY)
_g = importlib.util.spec_from_file_location("gen_act1_grid", os.path.join(HERE, "gen_act1_grid.py"))
GRIDGEN = importlib.util.module_from_spec(_g); _g.loader.exec_module(GRIDGEN)
_emit_one = GRIDGEN._emit_one


def _edge_openings_for_walls():
    """Map each room -> {edge: [along_coords]} for door gaps, from adjacency.
    Real connections (room touches hall) get a gap on BOTH sides."""
    op = {}
    doors = []          # (gx,gy,horizontal?,lock,msg) real locked doors
    fakes = []          # (gx,gy,horizontal?,lock,msg,has_room) fake doors
    seen_pairs = set()
    for (a, b, orient, x, y) in adjacency():
        # only connect room<->hall or hall<->hall (units don't touch each other by design)
        if not (a in is_hall or b in is_hall):
            continue
        key = tuple(sorted((a, b)))
        if key in seen_pairs:
            continue
        seen_pairs.add(key)
        # determine edges
        ax, ay, ahw, ahh = rects[a]; bx, by, bhw, bhh = rects[b]
        if orient == "V":       # vertical shared wall -> gap is a vertical slot
            ea = "E" if bx > ax else "W"; eb = "W" if bx > ax else "E"
            op.setdefault(a, {}).setdefault(ea, []).append(y)
            op.setdefault(b, {}).setdefault(eb, []).append(y)
            horiz = False
        else:                   # horizontal shared wall -> gap is horizontal
            ea = "S" if by > ay else "N"; eb = "N" if by > ay else "S"
            op.setdefault(a, {}).setdefault(ea, []).append(x)
            op.setdefault(b, {}).setdefault(eb, []).append(x)
            horiz = True
        # is this connection locked? (the non-hall room carries the lock)
        room = b if a in is_hall else a
        lock = LOCKS.get(room)
        if lock:
            doors.append((x, y, horiz, lock, "It won't open. The lock is beyond you."))
        elif room == POWER_ROOM and (a in is_hall and b in is_hall) is False:
            pass
    # Lobby<->Stairwell power gate (both may be rooms): add explicitly
    return op, doors


def gen():
    warnings = []
    op, real_doors = _edge_openings_for_walls()

    # ---- FAKE doors: pick empty spots on hall walls (mixed: locked / empty) --
    # We add a few decorative locked leaves + a couple tiny empty closets.
    fake_doors = [
        # (hall, edge, along, mode)  mode: 'locked' or 'empty'
        ("H2", "N", 360, "locked"),
        ("H2", "S", -360, "empty"),
        ("H1", "N", 360, "locked"),
        ("H1", "S", 360, "empty"),
        ("HG", "S", 360, "locked"),
    ]

    ext_lines, ext_id = [], {}
    def add_ext(k, t, p):
        if k not in ext_id:
            ext_id[k] = k; ext_lines.append(f'[ext_resource type="{t}" path="{p}" id="{k}"]')
    for k, (t, p) in A.EXT.items(): add_ext(k, t, p)
    add_ext("doorleaf", "PackedScene", "res://scenes/levels/DoorLeaf.tscn")
    for fid, path in A.FRAG_PATHS.items(): add_ext("frag_"+fid, "Resource", path)

    sub_lines, sub_id = [], {}
    def add_rect(w, h):
        key = f"rect_{int(w)}_{int(h)}"
        if key not in sub_id:
            sub_id[key] = key
            sub_lines.append(f'[sub_resource type="RectangleShape2D" id="{key}"]'); sub_lines.append(f"size = Vector2({w}, {h})")
        return key

    nodes = []
    xs = [rects[n][0]-rects[n][2] for n in rects]+[rects[n][0]+rects[n][2] for n in rects]
    ys = [rects[n][1]-rects[n][3] for n in rects]+[rects[n][1]+rects[n][3] for n in rects]
    minx, maxx, miny, maxy = min(xs)-60, max(xs)+60, min(ys)-60, max(ys)+60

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

    # ---- rooms ----
    for name in rects:
        cx, cy, hw, hh = rects[name]
        label, col = room_meta(name)
        nodes.append(f'[node name="{name}" type="Node2D" parent="."]')
        nodes.append(f"position = Vector2({cx}, {cy})")
        nodes.append("")
        nodes.append(f'[node name="Floor" type="Polygon2D" parent="{name}"]')
        fc = (0.12, 0.13, 0.15) if name in is_hall else col
        nodes.append(f"color = Color({fc[0]}, {fc[1]}, {fc[2]}, 1)")
        ix, iy = hw-2, hh-2
        nodes.append(f"polygon = PackedVector2Array({-ix}, {-iy}, {ix}, {-iy}, {ix}, {iy}, {-ix}, {iy})")
        nodes.append("")
        nodes.append(f'[node name="Walls" type="StaticBody2D" parent="{name}"]')
        nodes.append("collision_layer = 1"); nodes.append("collision_mask = 0"); nodes.append("")
        gaps = op.get(name, {})
        for edge in ("N", "S", "E", "W"):
            _emit_wall_edge(nodes, name, cx, cy, hw, hh, edge, gaps.get(edge, []), add_rect)
        if label:
            nodes.append(f'[node name="Label" type="Label" parent="{name}"]')
            nodes.append(f"offset_left = {-hw+6}.0"); nodes.append(f"offset_top = {-hh+4}.0")
            nodes.append(f"offset_right = {-hw+130}.0"); nodes.append(f"offset_bottom = {-hh+16}.0")
            nodes.append("theme_override_font_sizes/font_size = 7")
            nodes.append("theme_override_colors/font_color = Color(0.4, 0.42, 0.46, 1)")
            nodes.append(f'text = "{label}"'); nodes.append("")

    # ---- real locked doors (DoorLeaf) ----
    di = 0
    for (gx, gy, horiz, lock, msg) in real_doors:
        _emit_leaf(nodes, f"Leaf{di}", gx, gy, horiz, lock, msg); di += 1
    # power gate: find Stairwell<->Lobby door and add a leaf if present
    for (a, b, orient, x, y) in adjacency():
        if set((a, b)) == {"Stairwell", "Lobby"}:
            _emit_leaf(nodes, f"Leaf{di}", x, y, orient == "H", "power_restored",
                       "The stairwell is pitch black. No power to open the way down."); di += 1
            break

    # ---- fake doors ----
    fi = 0
    for (hall, edge, along, mode) in fake_doors:
        px, py, phw, phh = rects[hall]
        if edge in ("N", "S"):
            gx = px + along; gy = py - phh if edge == "N" else py + phh; horiz = True
        else:
            gx = px - phw if edge == "W" else px + phw; gy = py + along; horiz = False
        if mode == "locked":
            _emit_leaf(nodes, f"Fake{fi}", gx, gy, horiz, "never_opens",
                       "Locked. Something heavy is pushed against it from the other side.")
        else:
            # empty: a shallow closet behind the door (small room, nothing inside)
            _emit_empty_closet(nodes, f"FakeRoom{fi}", hall, edge, along, add_rect)
        fi += 1

    # ---- content + obstacles (reuse grid emitter logic via MAP) ----
    player_start = _emit_content(nodes, warnings)
    _emit_obstacles(nodes, warnings)

    nodes.append('[node name="Player" parent="." instance=ExtResource("player")]')
    nodes.append(f"position = Vector2({player_start[0]}, {player_start[1]})"); nodes.append("")
    nodes.append('[node name="HUD" parent="." instance=ExtResource("hud")]'); nodes.append("")

    load_steps = len(ext_lines)+len(sub_id)+1
    doc = f"[gd_scene load_steps={load_steps} format=3]\n\n"+"\n".join(ext_lines)+"\n\n"+"\n".join(sub_lines)+"\n\n"+"\n".join(nodes)
    open(OUT, "w").write(doc)
    print(f"Wrote {OUT} (rooms={len(rects)}, load_steps={load_steps})")
    if warnings:
        print("!!! WARNINGS:"); [print("  -", w) for w in warnings]
    else:
        print("VALIDATION: clean")


def _emit_wall_edge(nodes, name, cx, cy, hw, hh, edge, gaps, add_rect):
    def piece(wn, x, y, w, h):
        rid = add_rect(w, h)
        nodes.append(f'[node name="{wn}" type="CollisionShape2D" parent="{name}/Walls"]')
        nodes.append(f"position = Vector2({x}, {y})"); nodes.append(f'shape = SubResource("{rid}")'); nodes.append("")
        nodes.append(f'[node name="{wn}V" type="Polygon2D" parent="{name}"]')
        nodes.append("color = Color(0.26, 0.28, 0.32, 1)"); nodes.append(f"position = Vector2({x}, {y})")
        hvw, hvh = w/2.0, h/2.0
        nodes.append(f"polygon = PackedVector2Array({-hvw}, {-hvh}, {hvw}, {-hvh}, {hvw}, {hvh}, {-hvw}, {hvh})"); nodes.append("")
    if edge in ("N", "S"):
        wy = -hh if edge == "N" else hh
        span0, span1 = cx-hw, cx+hw
        cuts = sorted(gaps)
        pos = span0
        idx = 0
        for gc in cuts:
            left = gc-DOOR_HALF
            if left-pos > 2: piece(f"W{edge}{idx}", (pos+left)/2-cx, wy, left-pos, WALL_T); idx += 1
            pos = gc+DOOR_HALF
        if span1-pos > 2: piece(f"W{edge}{idx}", (pos+span1)/2-cx, wy, span1-pos, WALL_T)
        if not cuts: piece(f"W{edge}", 0, wy, 2*hw+WALL_T, WALL_T)
    else:
        wx = -hw if edge == "W" else hw
        span0, span1 = cy-hh, cy+hh
        cuts = sorted(gaps)
        pos = span0; idx = 0
        for gc in cuts:
            top = gc-DOOR_HALF
            if top-pos > 2: piece(f"W{edge}{idx}", wx, (pos+top)/2-cy, WALL_T, top-pos); idx += 1
            pos = gc+DOOR_HALF
        if span1-pos > 2: piece(f"W{edge}{idx}", wx, (pos+span1)/2-cy, WALL_T, span1-pos)
        if not cuts: piece(f"W{edge}", wx, 0, WALL_T, 2*hh+WALL_T)


def _emit_leaf(nodes, nm, gx, gy, horiz, lock, msg):
    nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("doorleaf")]')
    nodes.append(f"position = Vector2({gx}, {gy})")
    if horiz: nodes.append(f"leaf_size = Vector2({DOOR_HALF*2}, {WALL_T+2})")
    else: nodes.append(f"leaf_size = Vector2({WALL_T+2}, {DOOR_HALF*2})")
    nodes.append(f'required_flag = "{lock}"')
    nodes.append(f'locked_message = "{msg}"'); nodes.append("")


def _emit_empty_closet(nodes, nm, hall, edge, along, add_rect):
    px, py, phw, phh = rects[hall]
    cw, ch = 90, 80
    if edge in ("N", "S"):
        cx = px+along; cy = py-phh-ch if edge == "N" else py+phh+ch
    else:
        cx = px-phw-cw if edge == "W" else px+phw+cw; cy = py+along
    # floor
    nodes.append(f'[node name="{nm}" type="Node2D" parent="."]')
    nodes.append(f"position = Vector2({cx}, {cy})"); nodes.append("")
    nodes.append(f'[node name="Floor" type="Polygon2D" parent="{nm}"]')
    nodes.append("color = Color(0.1, 0.1, 0.12, 1)")
    nodes.append(f"polygon = PackedVector2Array({-cw+2}, {-ch+2}, {cw-2}, {-ch+2}, {cw-2}, {ch-2}, {-cw+2}, {ch-2})"); nodes.append("")
    nodes.append(f'[node name="Walls" type="StaticBody2D" parent="{nm}"]')
    nodes.append("collision_layer = 1"); nodes.append("collision_mask = 0"); nodes.append("")
    gap_edge = {"N": "S", "S": "N", "E": "W", "W": "E"}[edge]  # opening faces the hall
    _emit_wall_edge(nodes, nm, cx, cy, cw, ch, gap_edge, [ (cx if edge in ("N","S") else cy) ], add_rect)
    for e in ("N", "S", "E", "W"):
        if e != gap_edge:
            _emit_wall_edge(nodes, nm, cx, cy, cw, ch, e, [], add_rect)


def _emit_content(nodes, warnings):
    player_start = (0, 0)
    for entry in A.content:
        room, dx, dy, kind, p = entry[0], entry[1], entry[2], entry[3], entry[4]
        rn = MAP(room)
        if rn not in rects:
            warnings.append(f"content room {room}->{rn} missing"); continue
        cx, cy, hw, hh = rects[rn]
        gx = max(cx-hw+14, min(cx+hw-14, cx+dx))
        gy = max(cy-hh+14, min(cy+hh-14, cy+dy))
        if kind == "playerstart":
            player_start = (gx, gy); continue
        _emit_one(nodes, rn, gx, gy, kind, p)
    for entry in A.content:
        if entry[3] == "playerstart":
            rn = MAP(entry[0]); cx, cy, hw, hh = rects[rn]
            player_start = (cx+entry[1], cy+entry[2])
    return player_start


def _emit_obstacles(nodes, warnings):
    for (room, dx, dy, w, h, lbl) in A.obstacles:
        rn = MAP(room)
        if rn not in rects: continue
        cx, cy, hw, hh = rects[rn]
        dx = max(-(hw-14-w/2), min(hw-14-w/2, dx))
        dy = max(-(hh-14-h/2), min(hh-14-h/2, dy))
        gx, gy = cx+dx, cy+dy
        nm = f"Obs_{rn}_{abs(int(dx))}_{abs(int(dy))}"
        nodes.append(f'[node name="{nm}" parent="." instance=ExtResource("obstacle")]')
        nodes.append(f"position = Vector2({gx}, {gy})"); nodes.append(f"box_size = Vector2({w}, {h})")
        nodes.append(f'label_text = "{lbl}"'); nodes.append("")


if __name__ == "__main__":
    gen()
