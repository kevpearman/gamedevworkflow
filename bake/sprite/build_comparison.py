"""Side-by-side review images for the sprite style test.

Reads the PixelLab courier sheet and the baked sheets (via sheet_meta.json) and
writes, next to the baked sheets:
  comparison.png    rows: PixelLab courier / bake, hard pixel / bake, smooth /
                    silhouettes; then an in-game-scale strip at the game's 2x
  walk_compare.gif  the three walk cycles playing together at 4x

Review aids only, not game assets. Re-run after a bake:
  python3 bake/sprite/build_comparison.py
"""
import json
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
BG = (22, 24, 38, 255)        # palette #161826
INK = (169, 168, 184, 255)    # palette #A9A8B8
ZOOM = 4

cfg = json.load(open(os.path.join(ROOT, "bake/sprite/bake_config.json")))
out_dir = os.path.join(ROOT, cfg["out_dir"].replace("res://", ""))
meta = json.load(open(os.path.join(out_dir, "sheet_meta.json")))
pc, sc = meta["pixel_cell"], meta["smooth_cell"]


def cells(img, cell, idx):
    return [img.crop((i * cell, 0, i * cell + cell, cell)) for i in idx]


def anim(aid):
    a = next(a for a in meta["animations"] if a["id"] == aid)
    return list(range(a["first"], a["first"] + a["count"]))


courier = Image.open(os.path.join(ROOT, "art/characters/courier/courier_sheet.png")).convert("RGBA")
px = Image.open(os.path.join(out_dir, meta["files"]["pixel"])).convert("RGBA")
sm = Image.open(os.path.join(out_dir, meta["files"]["smooth"])).convert("RGBA")

# Courier sheet: 0 idle, 1-6 walk (see bake/build_courier_sheet.py).
rows = [
    ("PixelLab courier (48 px, hand-made 2D)", [c.resize((48 * ZOOM,) * 2, Image.NEAREST) for c in cells(courier, 48, [0] + list(range(1, 7)))]),
    ("3D bake, hard pixel (48 px cell, shown 4x)", [c.resize((pc * ZOOM,) * 2, Image.NEAREST) for c in cells(px, pc, anim("idle")[:1] + anim("walk"))]),
    ("3D bake, smooth (192 px cell, native)", [c.resize((pc * ZOOM,) * 2, Image.LANCZOS) for c in cells(sm, sc, anim("idle")[:1] + anim("walk"))]),
]
sil = []
for c in cells(px, pc, anim("idle")[:1] + anim("walk")):
    a = c.split()[3]
    s = Image.new("RGBA", c.size, (11, 12, 20, 255))
    s.putalpha(a)
    sil.append(s.resize((pc * ZOOM,) * 2, Image.NEAREST))
rows.append(("Silhouette test (flat black, hard pixel)", sil))

CW = 48 * ZOOM
label_h = 22
ncol = max(len(r[1]) for r in rows)
game = 2  # the game window is 640x360 shown at 1280x720
strip_h = 48 * game + label_h + 16
W = CW * ncol
H = len(rows) * (CW + label_h) + strip_h
out = Image.new("RGBA", (W, H), BG)
d = ImageDraw.Draw(out)
y = 0
for title, imgs in rows:
    if title.startswith("Silhouette"):
        out.paste((110, 112, 136, 255), (0, y, W, y + CW + label_h))  # #6E7088 so black reads
    d.text((8, y + 5), title, fill=INK if not title.startswith("Silhouette") else (11, 12, 20, 255))
    for i, im in enumerate(imgs):
        out.alpha_composite(im, (i * CW, y + label_h))
    y += CW + label_h

d.text((8, y + 5), "In-game scale (2x, as the 1280x720 window shows it): courier / hard pixel / smooth idle", fill=INK)
x = 8
for im in [cells(courier, 48, [0])[0], cells(px, pc, [0])[0]]:
    out.alpha_composite(im.resize((48 * game,) * 2, Image.NEAREST), (x, y + label_h + 8))
    x += 48 * game + 24
out.alpha_composite(cells(sm, sc, [0])[0].resize((48 * game,) * 2, Image.LANCZOS), (x, y + label_h + 8))
out.save(os.path.join(out_dir, "comparison.png"))

# Walk GIF: the courier walks at 200 ms/frame (6 frames); the bake at 8 frames/s.
cw = [c.resize((CW,) * 2, Image.NEAREST) for c in cells(courier, 48, range(1, 7))]
bw = [c.resize((CW,) * 2, Image.NEAREST) for c in cells(px, pc, anim("walk"))]
sw = [c.resize((CW,) * 2, Image.LANCZOS) for c in cells(sm, sc, anim("walk"))]
frames = []
step = 0.05
for k in range(48):
    t = k * step
    f = Image.new("RGBA", (CW * 3, CW), BG)
    f.alpha_composite(cw[int(t / 0.2) % len(cw)], (0, 0))
    f.alpha_composite(bw[int(t / 0.125) % len(bw)], (CW, 0))
    f.alpha_composite(sw[int(t / 0.125) % len(sw)], (CW * 2, 0))
    frames.append(f.convert("RGB"))
frames[0].save(os.path.join(out_dir, "walk_compare.gif"), save_all=True,
               append_images=frames[1:], duration=int(step * 1000), loop=0)
print("wrote comparison.png", out.size, "and walk_compare.gif")
