#!/usr/bin/env python3
"""M-B0 prototype: TWO rooms that share a wall with a real OPENING (no teleport).

Proof of concept for the "unified world" (doc 22, Model B):
  * rooms physically touch on a shared edge
  * the shared wall has a GAP (doorway) the player walks through
  * camera has limits computed from the world bounding box
  * NO teleport doors, NO markers

Emits scenes/levels/ProtoMB0.tscn. Standalone — does not touch Act1.
"""
OUT = "scenes/levels/ProtoMB0.tscn"
WALL_T = 6
DOOR_HALF = 26   # half-width of the doorway opening

# Two rooms sharing the vertical edge at x = 0.
# (name, cx, cy, hw, hh, label)
rooms = [
    ("RoomA", -200, 0, 200, 150, "ROOM A"),
    ("RoomB",  200, 0, 200, 150, "ROOM B"),
]
# Shared opening: on RoomA's East wall / RoomB's West wall, centered at y=0.
OPENING_Y = 0

ext = [
    ('level',  'Script',      'res://scenes/levels/Level.gd'),
    ('player', 'PackedScene', 'res://scenes/player/Player.tscn'),
    ('hud',    'PackedScene', 'res://scenes/ui/HUD.tscn'),
    ('mem',    'PackedScene', 'res://scenes/levels/MemoryObject.tscn'),
    ('frag',   'Resource',    'res://data/memories/mem_photograph.tres'),
]

def wall_segments(cx, cy, hw, hh, open_edge=None):
    """Return list of (name, x, y, w, h) collision rects for a room perimeter,
    leaving a gap on `open_edge` ('E'/'W') centered at OPENING_Y."""
    segs = []
    # Top & bottom (full)
    segs.append(("WTop", 0, -hh, 2*hw + WALL_T, WALL_T))
    segs.append(("WBot", 0,  hh, 2*hw + WALL_T, WALL_T))
    # Left
    if open_edge == "W":
        # split into two around the opening
        gap0 = OPENING_Y - cy - DOOR_HALF
        gap1 = OPENING_Y - cy + DOOR_HALF
        top_h = (gap0 - (-hh))
        bot_h = (hh - gap1)
        if top_h > 0:
            segs.append(("WLeftT", -hw, -hh + top_h/2, WALL_T, top_h))
        if bot_h > 0:
            segs.append(("WLeftB", -hw, gap1 + bot_h/2, WALL_T, bot_h))
    else:
        segs.append(("WLeft", -hw, 0, WALL_T, 2*hh + WALL_T))
    # Right
    if open_edge == "E":
        gap0 = OPENING_Y - cy - DOOR_HALF
        gap1 = OPENING_Y - cy + DOOR_HALF
        top_h = (gap0 - (-hh))
        bot_h = (hh - gap1)
        if top_h > 0:
            segs.append(("WRightT", hw, -hh + top_h/2, WALL_T, top_h))
        if bot_h > 0:
            segs.append(("WRightB", hw, gap1 + bot_h/2, WALL_T, bot_h))
    else:
        segs.append(("WRight", hw, 0, WALL_T, 2*hh + WALL_T))
    return segs

def gen():
    lines = []
    subs = []
    sub_ids = {}
    def rect(w, h):
        key = f"rect_{int(w)}_{int(h)}"
        if key not in sub_ids:
            sub_ids[key] = key
            subs.append(f'[sub_resource type="RectangleShape2D" id="{key}"]')
            subs.append(f"size = Vector2({w}, {h})")
        return key

    ext_lines = [f'[ext_resource type="{t}" path="{p}" id="{k}"]' for k, t, p in ext]

    n = []
    # World bounds for camera limits
    minx = min(cx - hw for _, cx, cy, hw, hh, _ in rooms)
    maxx = max(cx + hw for _, cx, cy, hw, hh, _ in rooms)
    miny = min(cy - hh for _, cx, cy, hw, hh, _ in rooms)
    maxy = max(cy + hh for _, cx, cy, hw, hh, _ in rooms)

    n.append('[node name="ProtoMB0" type="Node2D"]')
    n.append('script = ExtResource("level")')
    n.append('darkness_path = NodePath("Darkness")')
    n.append("camera_limit_enabled = true")
    n.append(f"camera_limits = Rect2({minx}, {miny}, {maxx - minx}, {maxy - miny})")
    n.append("")
    n.append('[node name="Darkness" type="CanvasModulate" parent="."]')
    n.append("color = Color(0.16, 0.17, 0.2, 1)")
    n.append("")

    for name, cx, cy, hw, hh, label in rooms:
        open_edge = "E" if name == "RoomA" else ("W" if name == "RoomB" else None)
        n.append(f'[node name="{name}" type="Node2D" parent="."]')
        n.append(f"position = Vector2({cx}, {cy})")
        n.append("")
        # Floor (slightly different tint per room so the two rooms read clearly)
        floor_col = "0.15, 0.17, 0.18" if name == "RoomA" else "0.17, 0.15, 0.16"
        n.append(f'[node name="Floor" type="Polygon2D" parent="{name}"]')
        n.append(f"color = Color({floor_col}, 1)")
        ix, iy = hw - 2, hh - 2
        n.append(f"polygon = PackedVector2Array({-ix}, {-iy}, {ix}, {-iy}, {ix}, {iy}, {-ix}, {iy})")
        n.append("")
        # Walls
        n.append(f'[node name="Walls" type="StaticBody2D" parent="{name}"]')
        n.append("collision_layer = 1")
        n.append("collision_mask = 0")
        n.append("")
        for wn, wx, wy, ww, wh in wall_segments(cx, cy, hw, hh, open_edge):
            rid = rect(ww, wh)
            n.append(f'[node name="{wn}" type="CollisionShape2D" parent="{name}/Walls"]')
            n.append(f"position = Vector2({wx}, {wy})")
            n.append(f'shape = SubResource("{rid}")')
            n.append("")
            # VISUAL for the wall so the player can SEE the wall + doorway gap.
            n.append(f'[node name="{wn}Vis" type="Polygon2D" parent="{name}"]')
            n.append("color = Color(0.28, 0.30, 0.34, 1)")
            n.append(f"position = Vector2({wx}, {wy})")
            hwv, hhv = ww / 2.0, wh / 2.0
            n.append(f"polygon = PackedVector2Array({-hwv}, {-hhv}, {hwv}, {-hhv}, {hwv}, {hhv}, {-hwv}, {hhv})")
            n.append("")
        # Label
        n.append(f'[node name="Label" type="Label" parent="{name}"]')
        n.append(f"offset_left = {-hw + 6}.0")
        n.append(f"offset_top = {-hh + 4}.0")
        n.append(f"offset_right = {-hw + 90}.0")
        n.append(f"offset_bottom = {-hh + 16}.0")
        n.append("theme_override_font_sizes/font_size = 10")
        n.append(f'text = "{label}"')
        n.append("")

    # A memory in Room B so there's something to walk to.
    n.append('[node name="Mem_photo" parent="." instance=ExtResource("mem")]')
    n.append("position = Vector2(300, -40)")
    n.append('fragment = ExtResource("frag")')
    n.append('verb = "The photograph"')
    n.append("")

    # Player in Room A. Camera limits are applied by Level.gd from camera_limits.
    n.append('[node name="Player" parent="." instance=ExtResource("player")]')
    n.append("position = Vector2(-200, 0)")
    n.append("")

    n.append('[node name="HUD" parent="." instance=ExtResource("hud")]')
    n.append("")

    load_steps = len(ext_lines) + len(sub_ids) + 1
    doc = f"[gd_scene load_steps={load_steps} format=3]\n\n" + "\n".join(ext_lines) + "\n\n" + "\n".join(subs) + "\n\n" + "\n".join(n)
    open(OUT, "w").write(doc)
    print(f"Wrote {OUT} (load_steps={load_steps})")
    print(f"World bounds: x[{minx},{maxx}] y[{miny},{maxy}] | opening at y={OPENING_Y} width={DOOR_HALF*2}")

if __name__ == "__main__":
    gen()
