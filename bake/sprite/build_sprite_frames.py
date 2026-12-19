"""Write a Godot SpriteFrames resource (.tres) from a bake's sheet_meta.json.

  python3 bake/sprite/build_sprite_frames.py <out_dir> <sheet key> [fps per anim]

e.g. python3 bake/sprite/build_sprite_frames.py art/characters/courier_tripo smooth_grade50

Frame rates default to each clip's real timing (frames / clip window) as
recorded by the bake config. Also writes an "away" animation (first idle
frame) because scripts/player.gd plays it at doors; the bake has no back view.
Regenerate after every bake; never hand-edit the .tres.
"""
import json
import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
out_dir, key = sys.argv[1], sys.argv[2]
meta = json.load(open(os.path.join(ROOT, out_dir, "sheet_meta.json")))
cfg = json.load(open(os.path.join(ROOT, meta["config"].replace("res://", ""))))
C = meta["smooth_cell"] if key.startswith("smooth") else meta["pixel_cell"]
sheet = "res://%s/%s" % (out_dir.strip("/"), meta["files"][key])

# Clip windows: the walk spans its whole clip, the idle its configured span.
lengths = {"idle": None, "walk": None}
anim_cfg = {a["id"]: a for a in cfg["animations"]}

lines = []
subs = []
for i in range(meta["frames"]):
    subs.append('[sub_resource type="AtlasTexture" id="F%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, 0, %d, %d)\n'
                % (i, i * C, C, C))

anims = []
for a in meta["animations"]:
    ac = anim_cfg[a["id"]]
    span = ac.get("span")
    fps = round(a["count"] / span, 3) if span else None
    anims.append((a["id"], list(range(a["first"], a["first"] + a["count"])), fps))
anims.append(("away", [meta["animations"][0]["first"]], 1.0))

# The walk clip length isn't in the config; pass it on the command line if
# known, else 12 frames over the Tripo walk's 2.333 s.
walk_len = float(sys.argv[3]) if len(sys.argv) > 3 else 2.333
body = []
for name, idx, fps in anims:
    if fps is None:
        fps = round(len(idx) / walk_len, 3)
    frames = ",\n".join('{\n"duration": 1.0,\n"texture": SubResource("F%d")\n}' % i for i in idx)
    body.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %s\n}' % (frames, name, fps))

text = '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n' % (len(subs) + 2)
text += '[ext_resource type="Texture2D" path="%s" id="1"]\n\n' % sheet
text += "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(body) + "]\n"
dst = os.path.join(ROOT, out_dir, "sprite_frames.tres")
open(dst, "w").write(text)
print("wrote", dst, "cell", C, "pivot", [p * C // meta["pixel_cell"] for p in meta["pivot"]])
