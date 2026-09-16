#!/usr/bin/env python3
"""Render an SVG floor plan by PARSING the generated Act1.tscn directly.

Unlike gen_floorplan_svg (which reads source data), this reads the ACTUAL scene,
so it shows real room walls, corridors, door leaves, obstacles and interactables
exactly as they exist in-game — and FLAGS any obstacle that overlaps a corridor
(the "blocked doorway" bug) in bright red.

Output: ../docs/act1_map.svg
"""
import re, os

_HERE = os.path.dirname(os.path.abspath(__file__))
_ROOT = os.path.dirname(_HERE)   # godot_project/
SCENE = os.path.join(_ROOT, "scenes/levels/Act1.tscn")
OUT = os.path.join(_ROOT, "../docs/act1_map.svg")

txt = open(SCENE).read()

# --- parse room nodes (Node2D children of root with a Floor polygon) ----------
# Rooms are: [node name="X" type="Node2D" parent="."] then position, then Floor.
rooms = {}     # name -> (cx, cy)
room_floor = {}  # name -> list of (x,y) polygon points (local)
node_pat = re.compile(r'\[node name="([^"]+)" type="Node2D" parent="\."\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)')
for m in node_pat.finditer(txt):
    rooms[m.group(1)] = (float(m.group(2)), float(m.group(3)))

# Floor polygons (to get room extents): search each room's Floor node
for name,(cx,cy) in rooms.items():
    fm = re.search(r'\[node name="Floor" type="Polygon2D" parent="%s"\]\ncolor = [^\n]+\npolygon = PackedVector2Array\(([^)]+)\)' % re.escape(name), txt)
    if fm:
        nums=[float(x) for x in fm.group(1).split(",")]
        pts=list(zip(nums[0::2],nums[1::2]))
        room_floor[name]=pts

def room_bounds(name):
    cx,cy=rooms[name]
    pts=room_floor.get(name)
    if not pts: return (cx-40,cy-40,cx+40,cy+40)
    xs=[p[0] for p in pts]; ys=[p[1] for p in pts]
    return (cx+min(xs), cy+min(ys), cx+max(xs), cy+max(ys))

# --- parse corridors (CorFloor polygons under Corridors) ----------------------
corridors=[]
for m in re.finditer(r'\[node name="CF\d+" type="Polygon2D" parent="Corridors"\]\ncolor = [^\n]+\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)\npolygon = PackedVector2Array\(([^)]+)\)', txt):
    px,py=float(m.group(1)),float(m.group(2))
    nums=[float(x) for x in m.group(3).split(",")]
    xs=nums[0::2]; ys=nums[1::2]
    corridors.append((px+min(xs),py+min(ys),px+max(xs),py+max(ys)))

# --- parse obstacles (Obs_ nodes, parent=".") --------------------------------
obstacles=[]
for m in re.finditer(r'\[node name="(Obs_[^"]+)" parent="\." instance=ExtResource\("obstacle"\)\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)\nbox_size = Vector2\(([-\d.]+), ([-\d.]+)\)\nlabel_text = "([^"]*)"', txt):
    gx,gy,w,h,lbl=float(m.group(2)),float(m.group(3)),float(m.group(4)),float(m.group(5)),m.group(6)
    obstacles.append((gx,gy,w,h,lbl))

# --- parse door leaves --------------------------------------------------------
leaves=[]
for m in re.finditer(r'\[node name="Leaf\d+" parent="\." instance=ExtResource\("doorleaf"\)\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)', txt):
    leaves.append((float(m.group(1)),float(m.group(2))))

# --- parse interactables (any node parent="." with position) generic ----------
inter=[]
for m in re.finditer(r'\[node name="((?:Mem|Read|Battery|Item|Hide|Chair|Safe|Song|FuseBox|Match|Gated|NPC|RecordsCabinet)[^"]*)" parent="\." instance=ExtResource\("[^"]+"\)\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)', txt):
    inter.append((m.group(1), float(m.group(2)), float(m.group(3))))

# player
pm=re.search(r'\[node name="Player" parent="\." instance=ExtResource\("player"\)\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)', txt)
player=(float(pm.group(1)),float(pm.group(2))) if pm else None

# --- overlap test: obstacle vs corridor --------------------------------------
def overlap(a,b):
    return a[0]<b[2] and a[2]>b[0] and a[1]<b[3] and a[3]>b[1]
blocking=set()
for i,(gx,gy,w,h,lbl) in enumerate(obstacles):
    obox=(gx-w/2,gy-h/2,gx+w/2,gy+h/2)
    for cor in corridors:
        if overlap(obox,cor):
            blocking.add(i)

# --- bounds ------------------------------------------------------------------
xs=[];ys=[]
for name in rooms:
    x0,y0,x1,y1=room_bounds(name); xs+=[x0,x1]; ys+=[y0,y1]
for c in corridors: xs+=[c[0],c[2]]; ys+=[c[1],c[3]]
minx,maxx=min(xs)-60,max(xs)+60; miny,maxy=min(ys)-60,max(ys)+60
W,H=maxx-minx,maxy-miny
def X(x): return x-minx
def Y(y): return y-miny

s=[]
s.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="monospace">')
s.append(f'<rect width="{W}" height="{H}" fill="#0c0d0f"/>')
s.append(f'<text x="20" y="34" fill="#c9a24a" font-size="26" font-weight="bold">OCCUPANT 7 — ACT 1 (WALKABLE MAP, dari Act1.tscn)</text>')
# corridors first (under rooms)
for c in corridors:
    s.append(f'<rect x="{X(c[0])}" y="{Y(c[1])}" width="{c[2]-c[0]}" height="{c[3]-c[1]}" fill="#20242c" stroke="#3a4048" stroke-width="2"/>')
# rooms
for name in rooms:
    x0,y0,x1,y1=room_bounds(name)
    s.append(f'<rect x="{X(x0)}" y="{Y(y0)}" width="{x1-x0}" height="{y1-y0}" fill="#1a2024" stroke="#3a4048" stroke-width="3"/>')
    s.append(f'<text x="{X((x0+x1)/2)}" y="{Y(y0)+18}" fill="#8a8f99" font-size="14" text-anchor="middle" font-weight="bold">{name}</text>')
# obstacles (red if blocking a corridor)
for i,(gx,gy,w,h,lbl) in enumerate(obstacles):
    col = "#e03030" if i in blocking else "#3d3226"
    edge= "#ff5050" if i in blocking else "#5c4a33"
    s.append(f'<rect x="{X(gx-w/2)}" y="{Y(gy-h/2)}" width="{w}" height="{h}" fill="{col}" stroke="{edge}" stroke-width="1.5"/>')
    s.append(f'<text x="{X(gx)}" y="{Y(gy)+3}" fill="#c9b090" font-size="9" text-anchor="middle">{lbl}</text>')
# door leaves
for (gx,gy) in leaves:
    s.append(f'<circle cx="{X(gx)}" cy="{Y(gy)}" r="8" fill="#b8863a" stroke="#000"/>')
    s.append(f'<text x="{X(gx)}" y="{Y(gy)-11}" fill="#b8863a" font-size="10" text-anchor="middle">LOCK</text>')
# interactables
for (nm,gx,gy) in inter:
    s.append(f'<circle cx="{X(gx)}" cy="{Y(gy)}" r="5" fill="#7fb4c9"/>')
# player
if player:
    s.append(f'<circle cx="{X(player[0])}" cy="{Y(player[1])}" r="10" fill="#dfe3ea" stroke="#000" stroke-width="2"/>')
    s.append(f'<text x="{X(player[0])}" y="{Y(player[1])-13}" fill="#dfe3ea" font-size="12" text-anchor="middle">START</text>')
# legend
s.append(f'<text x="20" y="{H-40}" fill="#8a8f99" font-size="13">Koridor=abu gelap · Ruang=abu · LOCK=pintu terkunci · biru=interaktif · MERAH=obstacle memblok koridor</text>')
s.append(f'<text x="20" y="{H-20}" fill="#e03030" font-size="14" font-weight="bold">OBSTACLE MEMBLOK KORIDOR: {len(blocking)}</text>')
s.append("</svg>")
open(OUT,"w").write("\n".join(s))
print(f"Wrote {OUT} ({int(W)}x{int(H)}) rooms={len(rooms)} corridors={len(corridors)} obstacles={len(obstacles)} leaves={len(leaves)} BLOCKING={len(blocking)}")
if blocking:
    for i in sorted(blocking):
        print("  BLOCK:", obstacles[i])
