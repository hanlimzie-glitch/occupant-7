#!/usr/bin/env python3
"""Render an SVG floor plan of Act 1 from the SAME data the level generator uses.

Because it imports gen_act1's rooms/connections/content/obstacles, the plan is
guaranteed to match the playable level 1:1 — a reliable reference for artists
(room shapes, doors between rooms, furniture placement, interactable spots).

Output: ../docs/act1_floorplan.svg  (SVG renders in the in-app viewer).
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_act1 as A

OUT = "../docs/act1_floorplan.svg"

# --- world bounds ------------------------------------------------------------
xs, ys = [], []
for cx, cy, hw, hh, *_ in A.rooms.values():
    xs += [cx - hw, cx + hw]; ys += [cy - hh, cy + hh]
minx, maxx = min(xs) - 60, max(xs) + 60
miny, maxy = min(ys) - 60, max(ys) + 60
W = maxx - minx
H = maxy - miny

# colors
C_BG = "#0c0d0f"
C_ROOM = "#1a2024"
C_ROOM_DARK = "#14181c"
C_WALL = "#3a4048"
C_LABEL = "#8a8f99"
C_DOOR = "#b8863a"
C_FURN = "#3d3226"
C_FURN_EDGE = "#5c4a33"
C_FURN_TXT = "#a08a63"
C_MEM = "#7fb4c9"     # memory
C_READ = "#9aa0aa"    # readable
C_PUZ = "#c9a24a"     # puzzle (seq/safe)
C_BED = "#8a5a3a"
C_HIDE = "#4a6e4a"
C_BAT = "#5aa0c0"
C_TENANT = "#b83a1e"
C_PLAYER = "#dfe3ea"

OPP = {"N": "S", "S": "N", "E": "W", "W": "E"}

def X(x): return x - minx
def Y(y): return y - miny

def edge_door_pos(room, edge):
    cx, cy, hw, hh, *_ = A.rooms[room]
    return {
        "N": (cx, cy - hh), "S": (cx, cy + hh),
        "W": (cx - hw, cy), "E": (cx + hw, cy),
    }[edge]

svg = []
svg.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
           f'viewBox="0 0 {W} {H}" font-family="monospace">')
svg.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="{C_BG}"/>')
svg.append(f'<text x="20" y="34" fill="{C_LABEL}" font-size="26" font-weight="bold">'
           f'OCCUPANT 7 — ACT 1 FLOOR PLAN (top-down, to scale)</text>')

# --- rooms -------------------------------------------------------------------
# For big-room cells, draw wall SEGMENTS only on non-shared edges so the merged
# L/+/T outline reads correctly (no internal wall lines).
def open_edges_for(name, cx, cy, hw, hh):
    grp = A.room_group.get(name)
    if not grp:
        return set()
    centers = A.group_centers[grp]
    sx, sy = 2 * hw, 2 * hh
    o = set()
    if (round(cx), round(cy - sy)) in centers: o.add("N")
    if (round(cx), round(cy + sy)) in centers: o.add("S")
    if (round(cx - sx), round(cy)) in centers: o.add("W")
    if (round(cx + sx), round(cy)) in centers: o.add("E")
    return o

for name, (cx, cy, hw, hh, label, col) in A.rooms.items():
    x, y = X(cx - hw), Y(cy - hh)
    w, h = hw * 2, hh * 2
    fill = C_ROOM_DARK if (col == A.C_DARK) else C_ROOM
    oe = open_edges_for(name, cx, cy, hw, hh)
    # Fill (no stroke), then draw only the closed edges as lines.
    svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"/>')
    edges = {
        "N": (x, y, x + w, y),
        "S": (x, y + h, x + w, y + h),
        "W": (x, y, x, y + h),
        "E": (x + w, y, x + w, y + h),
    }
    for e, (x1, y1, x2, y2) in edges.items():
        if e in oe:
            continue
        svg.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" '
                   f'stroke="{C_WALL}" stroke-width="4"/>')
    if label or not A.room_group.get(name):
        lab = label if label else name
        svg.append(f'<text x="{X(cx)}" y="{Y(cy - hh) + 20}" fill="{C_LABEL}" '
                   f'font-size="15" font-weight="bold" text-anchor="middle">{lab}</text>')

# --- doors (draw once per connection, as gaps/markers on both edges) ----------
for conn in A.connections:
    a, ea, b = conn[0], conn[1], conn[2]
    locked = len(conn) > 3
    for room, edge in ((a, ea), (b, OPP[ea])):
        dx, dy = edge_door_pos(room, edge)
        # door tick perpendicular to the wall
        if edge in ("N", "S"):
            svg.append(f'<rect x="{X(dx)-11}" y="{Y(dy)-5}" width="22" height="10" '
                       f'fill="{C_DOOR}" rx="2"/>')
        else:
            svg.append(f'<rect x="{X(dx)-5}" y="{Y(dy)-11}" width="10" height="22" '
                       f'fill="{C_DOOR}" rx="2"/>')
    if locked:
        dx, dy = edge_door_pos(a, ea)
        svg.append(f'<text x="{X(dx)}" y="{Y(dy)-8}" fill="{C_DOOR}" font-size="12" '
                   f'text-anchor="middle">LOCKED</text>')

# --- obstacles (furniture) ---------------------------------------------------
for (room, dx, dy, w, h, lbl) in A.obstacles:
    cx, cy, *_ = A.rooms[room]
    gx, gy = cx + dx, cy + dy
    svg.append(f'<rect x="{X(gx)-w/2}" y="{Y(gy)-h/2}" width="{w}" height="{h}" '
               f'fill="{C_FURN}" stroke="{C_FURN_EDGE}" stroke-width="1.5" rx="2"/>')
    svg.append(f'<text x="{X(gx)}" y="{Y(gy)+3}" fill="{C_FURN_TXT}" font-size="10" '
               f'text-anchor="middle">{lbl}</text>')

# --- content markers ---------------------------------------------------------
def dot(gx, gy, color, r=8):
    svg.append(f'<circle cx="{X(gx)}" cy="{Y(gy)}" r="{r}" fill="{color}" '
               f'stroke="#000" stroke-width="1"/>')

def clabel(gx, gy, txt, color):
    svg.append(f'<text x="{X(gx)}" y="{Y(gy)-12}" fill="{color}" font-size="11" '
               f'text-anchor="middle">{txt}</text>')

for (room, dx, dy, kind, p) in A.content:
    cx, cy, *_ = A.rooms[room]
    gx, gy = cx + dx, cy + dy
    if kind == "playerstart":
        svg.append(f'<circle cx="{X(gx)}" cy="{Y(gy)}" r="11" fill="{C_PLAYER}" '
                   f'stroke="#000" stroke-width="2"/>')
        clabel(gx, gy, "START", C_PLAYER)
    elif kind == "bed":
        dot(gx, gy, C_BED, 10); clabel(gx, gy, "BED (save)", C_BED)
    elif kind == "memory":
        dot(gx, gy, C_MEM); clabel(gx, gy, "\u25c8 " + p["frag"], C_MEM)
    elif kind == "read":
        dot(gx, gy, C_READ, 6); clabel(gx, gy, p["title"], C_READ)
    elif kind == "battery":
        dot(gx, gy, C_BAT, 6); clabel(gx, gy, "battery", C_BAT)
    elif kind == "hide":
        dot(gx, gy, C_HIDE, 8); clabel(gx, gy, "HIDE", C_HIDE)
    elif kind == "tenant":
        dot(gx, gy, C_TENANT, 10); clabel(gx, gy, "TENANT", C_TENANT)
    elif kind == "seq":
        dot(gx, gy, C_PUZ, 10); clabel(gx, gy, "PZ-01 pattern", C_PUZ)
    elif kind == "safe":
        lbl = "SAFE " + p.get("code", "") if p.get("code") else "PZ-08 records lock"
        dot(gx, gy, C_PUZ, 10); clabel(gx, gy, lbl, C_PUZ)
    elif kind == "match":
        dot(gx, gy, C_PUZ, 10); clabel(gx, gy, "PZ-05 mailroom", C_PUZ)
    elif kind == "gated":
        dot(gx, gy, C_MEM, 8); clabel(gx, gy, "\u25c8 tape (PZ-03)", C_MEM)
    elif kind == "item":
        dot(gx, gy, C_BAT, 6); clabel(gx, gy, "item", C_BAT)
    elif kind == "chair":
        dot(gx, gy, C_PUZ, 10); clabel(gx, gy, "PZ-01 chairs", C_PUZ)
    elif kind == "fuse":
        dot(gx, gy, "#d06a3a", 10); clabel(gx, gy, "PZ-06 fuse box", "#d06a3a")
    elif kind == "song":
        dot(gx, gy, C_PUZ, 9); clabel(gx, gy, "PZ-07 music box", C_PUZ)
    elif kind == "npc":
        col = "#d0b45a" if "Little" in p.get("speaker", "") else "#c0705a"
        dot(gx, gy, col, 10); clabel(gx, gy, "NPC: " + p.get("speaker", "?"), col)

# --- legend ------------------------------------------------------------------
lx, ly = 20, H - 190
items = [
    (C_PLAYER, "Player start"), (C_BED, "Bed / save+advance"),
    (C_MEM, "Memory (\u25c8)"), (C_READ, "Readable note"),
    (C_PUZ, "Puzzle / Safe"), (C_HIDE, "Hide spot"),
    (C_BAT, "Battery"), (C_TENANT, "Tenant (enemy)"),
    (C_DOOR, "Door (teleport)"), (C_FURN, "Furniture (blocks)"),
]
svg.append(f'<rect x="{lx-10}" y="{ly-24}" width="260" height="200" '
           f'fill="#000" fill-opacity="0.5" stroke="{C_WALL}"/>')
svg.append(f'<text x="{lx}" y="{ly-4}" fill="{C_LABEL}" font-size="14" '
           f'font-weight="bold">LEGEND</text>')
for i, (c, t) in enumerate(items):
    yy = ly + 18 + i * 17
    svg.append(f'<rect x="{lx}" y="{yy-9}" width="12" height="12" fill="{c}"/>')
    svg.append(f'<text x="{lx+20}" y="{yy+1}" fill="{C_LABEL}" font-size="12">{t}</text>')

svg.append("</svg>")
open(OUT, "w").write("\n".join(svg))
print(f"Wrote {OUT}  ({W}x{H}px, {len(A.rooms)} rooms, {len(A.obstacles)} furniture)")
