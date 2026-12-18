"""Build the courier sprite sheet from the PixelLab originals.

Sources (externally generated originals, see art/characters/courier/SOURCE.md):
  source/idle_east.png   48x48, idle facing right
  source/idle_north.png  48x48, facing away (used for the door turn-away)
  source/walk_east.gif   80x80, 6-frame walk facing right, 200 ms per frame

Output: courier_sheet.png, one row of 48x48 cells:
  0 idle, 1-6 walk, 7 away
The GIF uses a larger canvas at the same pixel scale, so its frames are
cropped to line the feet and body up with the idle frame. Re-run after
changing a source; never hand-edit the sheet (D9).
"""
import os
import sys
from PIL import Image

CELL = 48
# Offset of the 48x48 idle canvas inside the 80x80 GIF canvas, measured
# from the hood top and backpack edge (idle bbox top/left 1/11, GIF 17/28).
GIF_DX, GIF_DY = 17, 16

here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "characters", "courier")
src = os.path.join(here, "source")

idle = Image.open(os.path.join(src, "idle_east.png")).convert("RGBA")
away = Image.open(os.path.join(src, "idle_north.png")).convert("RGBA")
gif = Image.open(os.path.join(src, "walk_east.gif"))
walk = []
for i in range(gif.n_frames):
    gif.seek(i)
    f = gif.convert("RGBA").crop((GIF_DX, GIF_DY, GIF_DX + CELL, GIF_DY + CELL))
    walk.append(f)

cells = [idle] + walk + [away]
for c in cells:
    assert c.size == (CELL, CELL), c.size
sheet = Image.new("RGBA", (CELL * len(cells), CELL), (0, 0, 0, 0))
for i, c in enumerate(cells):
    sheet.alpha_composite(c, (i * CELL, 0))
out = os.path.join(here, "courier_sheet.png")
sheet.save(out)
print("wrote", out, sheet.size, "walk frames:", len(walk))
