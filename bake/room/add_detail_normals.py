#!/usr/bin/env python3
"""Adds surface detail to the room bake's normal maps.

The 3D normal pass only knows geometry (flat floors, flat wall faces). This
treats the colour pass's brightness as a height map and tilts each normal by
its slope, so concrete grain, panel seams and crate ribs catch 2D lights.
Run after bake/room/room_bake.tscn. Needs Pillow and numpy.

    python3 bake/room/add_detail_normals.py [strength]
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

STRENGTH = float(sys.argv[1]) if len(sys.argv) > 1 else 2.2
ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "rooms")


def detail(col_path, nrm_path):
    col = np.asarray(Image.open(col_path).convert("RGBA"), dtype=np.float32) / 255.0
    nrm = np.asarray(Image.open(nrm_path).convert("RGBA"), dtype=np.float32) / 255.0
    lum = col[..., 0] * 0.3 + col[..., 1] * 0.55 + col[..., 2] * 0.15
    gy, gx = np.gradient(lum)
    n = nrm[..., :3] * 2.0 - 1.0
    # Image rows grow downward; normal y points up the screen.
    n[..., 0] -= gx * STRENGTH
    n[..., 1] += gy * STRENGTH
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    out = np.concatenate([(n * 0.5 + 0.5), nrm[..., 3:4]], axis=-1)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA").save(nrm_path)


count = 0
for nrm_path in sorted(glob.glob(os.path.join(ROOT, "*", "*_n.png"))):
    col_path = nrm_path[:-6] + ".png"
    if os.path.exists(col_path):
        detail(col_path, nrm_path)
        count += 1
print(f"add_detail_normals: {count} maps")
