#!/usr/bin/env python3
"""Generate a labelled sprite-sheet TEMPLATE (SVG) for OCCUPANT 7 characters.

The template shows the exact grid an artist must follow so the CharacterAnimator
can slice it automatically. Output is SVG (crisp, viewable in-app); trace over it
at 32x48 per cell and export a 192x192 PNG named e.g. adam_sheet.png.
"""
OUT = "../docs/spritesheet_template.svg"
FW, FH = 32, 48          # frame size
COLS, ROWS = 6, 4        # grid
W, H = FW * COLS, FH * ROWS

ROW_LABELS = ["DOWN", "UP", "LEFT", "RIGHT"]
# columns: 0-1 idle, 2-5 walk
COL_LABELS = ["idle 1", "idle 2", "walk 1", "walk 2", "walk 3", "walk 4"]

SCALE = 4                # upscale so labels are readable in the doc
sw, sh = W * SCALE, H * SCALE

s = []
s.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{sw}" height="{sh + 60}" '
         f'viewBox="0 0 {sw} {sh + 60}" font-family="monospace">')
s.append(f'<rect x="0" y="0" width="{sw}" height="{sh + 60}" fill="#12141a"/>')
s.append(f'<text x="10" y="26" fill="#c9a24a" font-size="20" font-weight="bold">'
         f'OCCUPANT 7 — CHARACTER SPRITE SHEET TEMPLATE (192x192, frame 32x48)</text>')
oy = 44
# cells
for r in range(ROWS):
    for c in range(COLS):
        x, y = c * FW * SCALE, oy + r * FH * SCALE
        fill = "#1b2029" if (c < 2) else "#1e2630"
        s.append(f'<rect x="{x}" y="{y}" width="{FW*SCALE}" height="{FH*SCALE}" '
                 f'fill="{fill}" stroke="#3a4048" stroke-width="2"/>')
        # frame index + label
        s.append(f'<text x="{x+6}" y="{y+18}" fill="#8a8f99" font-size="12">'
                 f'{ROW_LABELS[r][:1]}·{COL_LABELS[c]}</text>')
        # a faint centered marker where the feet/anchor sit
        cx = x + FW * SCALE / 2
        s.append(f'<line x1="{cx}" y1="{y}" x2="{cx}" y2="{y+FH*SCALE}" '
                 f'stroke="#2a3038" stroke-width="1" stroke-dasharray="4 4"/>')
# row labels on the left margin (outside would overlap; draw at row tops)
for r in range(ROWS):
    y = oy + r * FH * SCALE
    s.append(f'<text x="4" y="{y+ FH*SCALE - 6}" fill="#c9a24a" font-size="13" '
             f'font-weight="bold" transform="rotate(-90 12 {y + FH*SCALE/2})">'
             f'{ROW_LABELS[r]}</text>')
s.append("</svg>")
open(OUT, "w").write("\n".join(s))
print(f"Wrote {OUT} ({sw}x{sh+60}px preview; real sheet = {W}x{H}px)")
