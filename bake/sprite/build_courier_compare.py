"""Review images for the Tripo courier bake (19 Dec 2026).

Writes art/characters/courier_tripo/comparison.png and walk_compare.gif:
the PixelLab courier (scaled up with hard pixels) against the Tripo bake in
three colour treatments: full palette snap, 50% palette grade, ungraded.
Shown at 1440p scale (288 px cells). Review aids only. Run after a bake:
  python3 bake/sprite/build_courier_compare.py
"""
import json
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "art/characters/courier_tripo")
BG = (22, 24, 38, 255)
INK = (169, 168, 184, 255)

meta = json.load(open(os.path.join(OUT, "sheet_meta.json")))
C = meta["smooth_cell"]
walk = next(a for a in meta["animations"] if a["id"] == "walk")
idle = next(a for a in meta["animations"] if a["id"] == "idle")
wf = list(range(walk["first"], walk["first"] + walk["count"]))


def cells(path, cell, idx, size, nearest=False):
    im = Image.open(path).convert("RGBA")
    return [im.crop((i * cell, 0, i * cell + cell, cell)).resize(
        (size, size), Image.NEAREST if nearest else Image.LANCZOS) for i in idx]


pl = os.path.join(ROOT, "art/characters/courier/courier_sheet.png")
# PixelLab: 48 px cell, 46 px figure. x6 puts its figure at ~the bake's height.
rows = [("PixelLab courier (hand-made 2D, scaled up)", cells(pl, 48, [0, 1, 2, 3, 4, 5, 6], C, True))]
pick = [idle["first"]] + wf[::2]
for title, f in [("Tripo bake: full palette snap (16 colours)", "sheet_smooth.png"),
                 ("Tripo bake: 50% palette grade", "sheet_smooth_grade50.png"),
                 ("Tripo bake: no grade (model's own colours, bake lighting)", "sheet_smooth_grade00.png")]:
    rows.append((title, cells(os.path.join(OUT, f), C, pick, C)))

lh = 24
W = C * max(len(r[1]) for r in rows)
out = Image.new("RGBA", (W, len(rows) * (C + lh)), BG)
d = ImageDraw.Draw(out)
for k, (t, ims) in enumerate(rows):
    y = k * (C + lh)
    d.text((8, y + 6), t, fill=INK)
    for i, im in enumerate(ims):
        out.alpha_composite(im, (i * C, y + lh))
out.save(os.path.join(OUT, "comparison.png"))

# Walk GIF: PixelLab 6 frames at 200 ms; the bake's clip is 2.33 s over 12 frames.
pw = cells(pl, 48, range(1, 7), C, True)
tw = [cells(os.path.join(OUT, f), C, wf, C) for f in
      ["sheet_smooth.png", "sheet_smooth_grade50.png", "sheet_smooth_grade00.png"]]
step = 0.05
dur = 2.333 / walk["count"]
frames = []
for k in range(int(2.4 / step)):
    t = k * step
    f = Image.new("RGBA", (C * 4, C), BG)
    f.alpha_composite(pw[int(t / 0.2) % 6], (0, 0))
    for j, seq in enumerate(tw):
        f.alpha_composite(seq[int(t / dur) % len(seq)], (C * (j + 1), 0))
    frames.append(f.convert("RGB"))
frames[0].save(os.path.join(OUT, "walk_compare.gif"), save_all=True,
               append_images=frames[1:], duration=int(step * 1000), loop=0)
print("wrote comparison.png", out.size, "and walk_compare.gif")
