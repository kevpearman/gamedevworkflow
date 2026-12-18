#!/usr/bin/env python3
"""Derive the west corridor's 3D bake scene from the hand-owned 2D room file.

The 2D .tscn is the source of truth for collision, doors, spawns and props.
This script reads it and emits a 3D scene whose only job is to be rendered
into plates. The plate cannot drift from the collision, because the collision
generates the plate.

Two things the 2D file cannot supply, and which are therefore *declared* here:

  DEPTH.  A 2D block is flat and carries only a z_index. Where it sits in z,
          and how thick it is, is in PLACEMENT below.

  STRUCTURE.  Floor, ceiling and side walls exist in the 2D file as flat
          side-on stand-ins. They have no 3D form to recover -- a floor seen
          edge-on is a coloured band, not a surface. Those are replaced by
          authored 3D geometry in _structure().

Everything else -- pillars, wainscot, bench, locker -- comes straight out of
the room file and follows it automatically.

CAMERA.  Orthographic, tilted down. The tilt is what makes the floor exist at
all; a dead-on orthographic camera shows no horizontal surface. Because the
projection stays orthographic, the tilt keeps the room-space -> plate-pixel
mapping affine: a point on the player plane at room y maps to a plate row that
is a linear function of y, exactly invertible. That is what lets the tests
assert in room coordinates against plate pixels.
"""

import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "scenes" / "rooms" / "west_corridor.tscn"
OUT = ROOT / "bake" / "corridor_3d.tscn"
META = ROOT / "bake" / "bake_meta.json"

# --- coordinate contract -----------------------------------------------------
ROOM_W, ROOM_H = 1400, 400
FLOOR_Y = 300.0        # room y of the walking surface; player origin sits here
CEIL_Y = 24.0
Z_SCALE = 3.0
TILT_DEG = 34.0        # camera pitch, downward
CAM_Z = 260.0          # camera z; the player plane is z = 0
Z_BACK = -90.0         # back wall face
Z_FRONT = 215.0        # front edge of the floor, nearest camera
PLAYER_Z = 0.0

# Depth encoding window, in camera distance, bracketing the room's range.
Z_NEAR_ENC = 175.0
Z_FAR_ENC = 660.0

TILT = math.radians(TILT_DEG)
SIN_T, COS_T = math.sin(TILT), math.cos(TILT)

CAM_PY = -(ROOM_H / 2.0) + CAM_Z * math.tan(TILT)
CAM_PX = ROOM_W / 2.0
ORTHO_SIZE = float(ROOM_H)   # aspect is ROOM_W/ROOM_H, so x extent = ROOM_W


def row_of(room_y, z):
    """Plate row for a room-space point. The whole projection reduces to this
    one affine expression -- orthographic plus tilt stays linear, which is what
    keeps the plate checkable against room coordinates."""
    return ROOM_H / 2.0 + (room_y - ROOM_H / 2.0) * COS_T + z * SIN_T


def y_for_row(row, z):
    """Inverse: what room y puts a thing at this z on this plate row."""
    return (row - ROOM_H / 2.0 - z * SIN_T) / COS_T + ROOM_H / 2.0


def cam_dist(room_y, z):
    wy = -room_y
    return -((wy - CAM_PY) * SIN_T + (z - CAM_Z) * COS_T)


def depth_norm(room_y, z):
    return (cam_dist(room_y, z) - Z_NEAR_ENC) / (Z_FAR_ENC - Z_NEAR_ENC)


PLACEMENT = {
    "BackWall":      (Z_BACK + 10.0, 20.0),
    "Wainscot":      (Z_BACK + 26.0, 6.0),
    "WainscotRail":  (Z_BACK + 30.0, 5.0),
    "CeilingBand":   (Z_BACK + 26.0, 6.0),
    "Bench":         (34.0, 46.0),
    "Locker":        (26.0, 36.0),
}
DEFAULT_THICKNESS = 8.0
PILLAR_THICKNESS = 46.0
PILLAR_Z = 30.0

REPLACED = {"BackWall", "Floor", "Ceiling", "WallL", "WallR"}
DROPPED = {
    "Window0", "Window1", "Window2", "Window3", "Window4",
    "Pool0", "Pool1", "Pool2", "Pool3", "Pool4",
    "PillarEdge0", "PillarEdge1", "PillarEdge2", "PillarEdge3",
    "Mullion0", "Mullion1", "Mullion2", "Mullion3", "Mullion4",
    "Transom0", "Transom1", "Transom2", "Transom3", "Transom4",
}

WINDOW_XS = [220, 460, 700, 940, 1180]
WINDOW_W, WINDOW_H = 150, 150
WINDOW_CY = 190

STONE = (0.34, 0.35, 0.44)
STONE_DARK = (0.27, 0.28, 0.35)
FLOOR_RGB = (0.30, 0.31, 0.38)


def parse_blocks(text):
    blocks = []
    for chunk in re.split(r"\n\[node ", text):
        if "2_block" not in chunk:
            continue
        name = re.search(r'name="([^"]+)"', chunk)
        pos = re.search(r"position = Vector2\(([-\d.]+), ([-\d.]+)\)", chunk)
        size = re.search(r"size = Vector2\(([-\d.]+), ([-\d.]+)\)", chunk)
        col = re.search(r"color = Color\(([-\d.]+), ([-\d.]+), ([-\d.]+)", chunk)
        depth = re.search(r"depth = ([-\d]+)", chunk)
        if not (name and pos and size):
            continue
        blocks.append({
            "name": name.group(1),
            "pos": (float(pos.group(1)), float(pos.group(2))),
            "size": (float(size.group(1)), float(size.group(2))),
            "color": tuple(float(col.group(i)) for i in (1, 2, 3)) if col else STONE,
            "depth": int(depth.group(1)) if depth else 0,
            "solid": "solid = false" not in chunk,
        })
    return blocks


class Emitter:
    def __init__(self):
        self.nodes, self.subs, self._mats = [], [], {}

    def material(self, rgb, rough=0.9, emit=0.0):
        key = (round(rgb[0], 4), round(rgb[1], 4), round(rgb[2], 4), rough, emit)
        if key in self._mats:
            return self._mats[key]
        mid = "m%d" % len(self._mats)
        self._mats[key] = mid
        body = ('[sub_resource type="StandardMaterial3D" id="%s"]\n'
                'albedo_color = Color(%.4f, %.4f, %.4f, 1)\n'
                'roughness = %.2f\n' % (mid, rgb[0], rgb[1], rgb[2], rough))
        if emit > 0.0:
            body += ('emission_enabled = true\n'
                     'emission = Color(%.4f, %.4f, %.4f, 1)\n'
                     'emission_energy_multiplier = %.3f\n'
                     % (rgb[0], rgb[1], rgb[2], emit))
        self.subs.append(body)
        return mid

    def box(self, name, cx, cy, cz, sx, sy, sz, rgb, rough=0.9, emit=0.0):
        mid = self.material(rgb, rough, emit)
        bid = "b%d" % len(self.nodes)
        self.subs.append('[sub_resource type="BoxMesh" id="%s"]\n'
                         'size = Vector3(%.3f, %.3f, %.3f)\n' % (bid, sx, sy, sz))
        self.nodes.append(
            '[node name="%s" type="MeshInstance3D" parent="Geometry"]\n'
            'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, %.3f, %.3f)\n'
            'mesh = SubResource("%s")\n'
            'surface_material_override/0 = SubResource("%s")\n'
            % (name, cx, -cy, cz, bid, mid))

    def slab(self, name, x0, x1, y, z0, z1, thick, rgb, rough=0.9, down=True):
        cy = y + (thick / 2.0 if down else -thick / 2.0)
        self.box(name, (x0 + x1) / 2.0, cy, (z0 + z1) / 2.0,
                 x1 - x0, thick, z1 - z0, rgb, rough)

    def sun(self, name, yaw_deg, pitch_deg, energy, rgb):
        y, p = math.radians(yaw_deg), math.radians(pitch_deg)
        cy_, sy_ = math.cos(y), math.sin(y)
        cp, sp = math.cos(p), math.sin(p)
        bx = (cy_, 0.0, -sy_)
        by = (sy_ * sp, cp, cy_ * sp)
        bz = (sy_ * cp, -sp, cy_ * cp)
        self.nodes.append(
            '[node name="%s" type="DirectionalLight3D" parent="Lights"]\n'
            'transform = Transform3D(%.5f, %.5f, %.5f, %.5f, %.5f, %.5f, '
            '%.5f, %.5f, %.5f, %.3f, %.3f, %.3f)\n'
            'light_color = Color(%.3f, %.3f, %.3f, 1)\n'
            'light_energy = %.3f\n'
            'shadow_enabled = true\n'
            'directional_shadow_max_distance = 1200.0\n'
            % (name, bx[0], bx[1], bx[2], by[0], by[1], by[2],
               bz[0], bz[1], bz[2], 700.0, -100.0, 200.0,
               rgb[0], rgb[1], rgb[2], energy))

    def omni(self, name, cx, cy, cz, energy, rng, rgb):
        self.nodes.append(
            '[node name="%s" type="OmniLight3D" parent="Lights"]\n'
            'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, %.3f, %.3f)\n'
            'light_color = Color(%.3f, %.3f, %.3f, 1)\n'
            'light_energy = %.3f\n'
            'omni_range = %.1f\n'
            'omni_attenuation = 0.6\n'
            % (name, cx, -cy, cz, rgb[0], rgb[1], rgb[2], energy, rng))


def _structure(e):
    """Authored 3D form for the blocks that have none in 2D."""
    e.slab("Floor", 0, ROOM_W, FLOOR_Y, Z_BACK, Z_FRONT, 24, FLOOR_RGB, 0.86)
    # No ceiling slab. Under orthographic projection every horizontal surface
    # shows its top face, so a ceiling renders as a roof seen from above --
    # an impossible room. Fixed-camera games crop the ceiling; so do we. What
    # remains is a cornice on the back wall, which reads as "there is a
    # ceiling up there" without asserting a surface.
    e.box("Cornice", ROOM_W / 2, CEIL_Y + 10, Z_BACK + 24, ROOM_W, 26, 34,
          STONE_DARK, 0.95)

    e.box("WallL", 12, (CEIL_Y + FLOOR_Y) / 2, (Z_BACK + Z_FRONT) / 2,
          24, FLOOR_Y - CEIL_Y, Z_FRONT - Z_BACK, STONE_DARK)
    e.box("WallR", ROOM_W - 12, (CEIL_Y + FLOOR_Y) / 2, (Z_BACK + Z_FRONT) / 2,
          24, FLOOR_Y - CEIL_Y, Z_FRONT - Z_BACK, STONE_DARK)

    wz, wt = Z_BACK + 10.0, 20.0
    top = WINDOW_CY - WINDOW_H / 2.0
    bot = WINDOW_CY + WINDOW_H / 2.0
    e.box("WallTop", ROOM_W / 2, top / 2, wz, ROOM_W, top, wt, STONE)
    e.box("WallBottom", ROOM_W / 2, (bot + FLOOR_Y) / 2, wz,
          ROOM_W, FLOOR_Y - bot, wt, STONE)

    spans, edge = [], 0.0
    for wx in WINDOW_XS:
        spans.append((edge, wx - WINDOW_W / 2.0))
        edge = wx + WINDOW_W / 2.0
    spans.append((edge, float(ROOM_W)))
    for i, (x0, x1) in enumerate(spans):
        if x1 - x0 > 0.5:
            e.box("WallPier%d" % i, (x0 + x1) / 2, WINDOW_CY, wz,
                  x1 - x0, WINDOW_H, wt, STONE)

    for i, wx in enumerate(WINDOW_XS):
        e.box("Mullion%d" % i, wx, WINDOW_CY, wz, 9, WINDOW_H, wt + 8,
              (0.17, 0.17, 0.22), 0.55)
        e.box("Transom%d" % i, wx, WINDOW_CY, wz, WINDOW_W, 9, wt + 8,
              (0.17, 0.17, 0.22), 0.55)
        e.box("Sill%d" % i, wx, bot + 5, wz + 14, WINDOW_W + 22, 10, 30,
              (0.38, 0.38, 0.45), 0.8)

    # The courtyard sits far back in z, so the tilt pushes it a long way up the
    # plate. Place it by the plate rows it should occupy and solve for room y,
    # rather than guessing a y and finding it off-frame.
    for name, z, r0, r1, rgb, emit in [
        ("CourtSky",    -340.0, -60.0, 120.0, (0.58, 0.68, 0.86), 0.95),
        ("CourtWall",   -310.0, 100.0, 250.0, (0.33, 0.34, 0.40), 0.30),
        ("CourtGround", -250.0, 240.0, 440.0, (0.27, 0.29, 0.31), 0.20),
    ]:
        cy = y_for_row((r0 + r1) / 2.0, z)
        e.box(name, ROOM_W / 2, cy, z, ROOM_W + 900, r1 - r0, 12, rgb, 1.0, emit=emit)


def build():
    blocks = parse_blocks(SRC.read_text())
    e = Emitter()
    _structure(e)

    derived = 0
    for b in blocks:
        if b["name"] in DROPPED or b["name"] in REPLACED:
            continue
        cx, cy = b["pos"]
        sx, sy = b["size"]
        is_pillar = b["name"].startswith("Pillar")
        if b["name"] in PLACEMENT:
            cz, sz = PLACEMENT[b["name"]]
        elif is_pillar:
            cz, sz = PILLAR_Z, PILLAR_THICKNESS
        else:
            cz, sz = b["depth"] * Z_SCALE, DEFAULT_THICKNESS
        rgb, rough = b["color"], 0.92
        if is_pillar:
            rgb, rough = (0.33, 0.32, 0.37), 0.7
            cy = (CEIL_Y + FLOOR_Y) / 2.0
            sy = FLOOR_Y - CEIL_Y
        e.box(b["name"], cx, cy, cz, sx, sy, sz, rgb, rough)
        derived += 1

    e.sun("Daylight", 203.0, -32.0, 2.6, (0.80, 0.88, 1.00))
    e.sun("EdgeKey", -32.0, -12.0, 0.85, (0.98, 0.82, 0.62))
    e.omni("WarmL", 150, 110, 70, 22.0, 340, (1.00, 0.72, 0.42))
    e.omni("WarmR", 1260, 110, 70, 22.0, 340, (1.00, 0.72, 0.42))
    return e, derived, len(blocks)


def main():
    e, derived, total = build()

    env = ('[sub_resource type="Environment" id="env"]\n'
           'background_mode = 1\n'
           'background_color = Color(0.03, 0.03, 0.045, 1)\n'
           'ambient_light_source = 2\n'
           'ambient_light_color = Color(0.30, 0.33, 0.44, 1)\n'
           'ambient_light_energy = 0.62\n'
           'tonemap_mode = 2\n'
           'tonemap_exposure = 1.05\n'
           'tonemap_white = 3.0\n')

    bx = (1.0, 0.0, 0.0)
    by = (0.0, COS_T, -SIN_T)
    bz = (0.0, SIN_T, COS_T)
    cam = ('[node name="Camera" type="Camera3D" parent="."]\n'
           'transform = Transform3D(%.6f, %.6f, %.6f, %.6f, %.6f, %.6f, '
           '%.6f, %.6f, %.6f, %.3f, %.3f, %.3f)\n'
           'projection = 1\n'
           'size = %.4f\n'
           'near = 1.0\n'
           'far = 900.0\n'
           'current = true\n'
           % (bx[0], bx[1], bx[2], by[0], by[1], by[2], bz[0], bz[1], bz[2],
              CAM_PX, CAM_PY, CAM_Z, ORTHO_SIZE))

    out = ('[gd_scene load_steps=%d format=3]\n\n' % (len(e.subs) + 2)
           + "".join(s + "\n" for s in e.subs)
           + env + "\n"
           + '[node name="Corridor3D" type="Node3D"]\n\n'
           + '[node name="WorldEnvironment" type="WorldEnvironment" parent="."]\n'
             'environment = SubResource("env")\n\n'
           + cam + "\n"
           + '[node name="Geometry" type="Node3D" parent="."]\n\n'
           + '[node name="Lights" type="Node3D" parent="."]\n\n'
           + "\n".join(e.nodes))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(out)

    meta = {
        "room": "west_corridor",
        "room_w": ROOM_W, "room_h": ROOM_H,
        "floor_y": FLOOR_Y,
        "tilt_deg": TILT_DEG, "sin_tilt": SIN_T, "cos_tilt": COS_T,
        "cam_px": CAM_PX, "cam_py": CAM_PY, "cam_z": CAM_Z,
        "ortho_size": ORTHO_SIZE,
        "z_near_enc": Z_NEAR_ENC, "z_far_enc": Z_FAR_ENC,
        "player_z": PLAYER_Z,
        "tan_tilt": math.tan(TILT),
        "z_back": Z_BACK, "z_front": Z_FRONT,
        # Plate row of the player's walking surface. The 2D room's floor line
        # is y=300, but the tilt puts its rendered position here, so the
        # backdrop is drawn with this offset and collision is left alone.
        "floor_row": row_of(FLOOR_Y, PLAYER_Z),
        "row_offset": row_of(FLOOR_Y, PLAYER_Z) - FLOOR_Y,
        "player_depth_at_floor": depth_norm(FLOOR_Y, PLAYER_Z),
        "depth_per_room_y": (depth_norm(FLOOR_Y + 1.0, PLAYER_Z)
                             - depth_norm(FLOOR_Y, PLAYER_Z)),
        "probe": {
            "back_wall": depth_norm(WINDOW_CY, Z_BACK + 10.0),
            "pillar": depth_norm(FLOOR_Y - 100, PILLAR_Z),
            "courtyard": depth_norm(200, -340.0),
        },
    }
    META.write_text(json.dumps(meta, indent=2) + "\n")

    print("parsed %d blocks; %d derived, %d replaced, %d dropped"
          % (total, derived, len(REPLACED), len(DROPPED)))
    print("wrote %s (%d bytes)" % (OUT.relative_to(ROOT), OUT.stat().st_size))
    print("tilt %.1f deg, ortho size %.2f, cam (%.1f, %.1f, %.1f)"
          % (TILT_DEG, ORTHO_SIZE, CAM_PX, CAM_PY, CAM_Z))
    print("floor spans plate rows %.1f (at wall) .. %.1f (front edge)"
          % (row_of(FLOOR_Y, Z_BACK), row_of(FLOOR_Y, Z_FRONT)))
    print("player walking surface renders at plate row %.2f (offset %+.2f)"
          % (row_of(FLOOR_Y, PLAYER_Z), row_of(FLOOR_Y, PLAYER_Z) - FLOOR_Y))
    print("depth norms: player@floor %.4f | wall %.4f | pillar %.4f | court %.4f"
          % (meta["player_depth_at_floor"], meta["probe"]["back_wall"],
             meta["probe"]["pillar"], meta["probe"]["courtyard"]))


if __name__ == "__main__":
    sys.exit(main())
