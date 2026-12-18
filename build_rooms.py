#!/usr/bin/env python3
"""Emits the room .tscn files.

The rooms are long lists of positioned blocks, so authoring them by hand is
error-prone arithmetic. Generating them keeps the level *data* in one readable
place while the emitted .tscn stays plain text and diffable.
"""

C = {
    "backwall":   (0.135, 0.14, 0.205),
    "backwall2":  (0.185, 0.19, 0.265),
    "window":     (0.40, 0.50, 0.72),
    "windowdim":  (0.25, 0.31, 0.48),
    "lightpool":  (0.29, 0.31, 0.42),
    "structure":  (0.28, 0.29, 0.39),
    "structure2": (0.34, 0.35, 0.46),
    "trim":       (0.42, 0.34, 0.24),
    "fg":         (0.043, 0.047, 0.075),
    "fg2":        (0.065, 0.07, 0.105),
    "prop":       (0.38, 0.33, 0.36),
    "screen":     (0.35, 0.72, 0.62),
    "blood":      (0.34, 0.12, 0.15),
    "debris":     (0.30, 0.27, 0.24),
    "carpet":     (0.35, 0.17, 0.19),
    "sconceglow": (0.95, 0.72, 0.40),
    "fgedge":     (0.16, 0.16, 0.22),
}


def col(name, a=1.0):
    r, g, b = C[name]
    return "Color(%s, %s, %s, %s)" % (r, g, b, a)


class Scene:
    def __init__(self, name, script, bounds):
        self.name = name
        self.script = script
        self.bounds = bounds
        self.groups = {}
        self.order = []
        self.n = 0

    def group(self, g):
        if g not in self.groups:
            self.groups[g] = []
            self.order.append(g)
        return self.groups[g]

    def block(self, g, pos, size, color, solid=True, depth=0, name=None):
        self.n += 1
        self.group(g).append((
            "block", name or "B%d" % self.n, pos, size, color, solid, depth))

    def door(self, g, pos, **kw):
        self.n += 1
        self.group(g).append(("door", kw.pop("name", "D%d" % self.n), pos, kw))

    def stairs(self, g, pos, top, **kw):
        self.n += 1
        self.group(g).append(("stairs", kw.pop("name", "S%d" % self.n), pos, top, kw))

    def marker(self, g, pos, name):
        self.group(g).append(("marker", name, pos))

    def render(self):
        ext = [
            ('Script', 'res://scripts/room.gd', '1_room'),
            ('PackedScene', 'res://scenes/block.tscn', '2_block'),
            ('PackedScene', 'res://scenes/door.tscn', '3_door'),
            ('PackedScene', 'res://scenes/stairs.tscn', '4_stairs'),
        ]
        out = ["[gd_scene load_steps=%d format=3]\n" % (len(ext) + 1)]
        for t, p, i in ext:
            out.append('[ext_resource type="%s" path="%s" id="%s"]' % (t, p, i))
        b = self.bounds
        out.append('\n[node name="%s" type="Node2D"]' % self.name)
        out.append('script = ExtResource("1_room")')
        out.append('bounds = Rect2(%s, %s, %s, %s)\n' % b)

        for g in self.order:
            parent_type = "Node2D"
            out.append('[node name="%s" type="%s" parent="."]' % (g, parent_type))
            out.append("")
            for item in self.groups[g]:
                kind = item[0]
                if kind == "block":
                    _, nm, pos, size, color, solid, depth = item
                    out.append('[node name="%s" parent="%s" instance=ExtResource("2_block")]' % (nm, g))
                    out.append("position = Vector2(%s, %s)" % pos)
                    out.append("size = Vector2(%s, %s)" % size)
                    out.append("color = %s" % color)
                    if not solid:
                        out.append("solid = false")
                    if depth:
                        out.append("depth = %d" % depth)
                    out.append("")
                elif kind == "door":
                    _, nm, pos, kw = item
                    out.append('[node name="%s" parent="%s" instance=ExtResource("3_door")]' % (nm, g))
                    out.append("position = Vector2(%s, %s)" % pos)
                    for k, v in kw.items():
                        out.append("%s = %s" % (k, v))
                    out.append("")
                elif kind == "stairs":
                    _, nm, pos, top, kw = item
                    out.append('[node name="%s" parent="%s" instance=ExtResource("4_stairs")]' % (nm, g))
                    out.append("position = Vector2(%s, %s)" % pos)
                    for k, v in kw.items():
                        out.append("%s = %s" % (k, v))
                    out.append("")
                    out.append('[node name="Top" parent="%s/%s" index="1"]' % (g, nm))
                    out.append("position = Vector2(%s, %s)" % top)
                    out.append("")
                elif kind == "marker":
                    _, nm, pos = item
                    out.append('[node name="%s" type="Marker2D" parent="%s"]' % (nm, g))
                    out.append("position = Vector2(%s, %s)" % pos)
                    out.append("")
        return "\n".join(out) + "\n"


# ---------------------------------------------------------------- main hall --
# Vertical budget is the whole design here. The viewport is 360px tall, so the
# ground floor line and the balcony line must both fit inside it or the
# sightline -- the entire reason for the atrium -- never lands.
# Floor 470, balcony 250, world 520. Camera sits ~95px above the player.
GY, BY = 470, 250
hall = Scene("Hall", "room", (0, 0, 1920, 560))

# Backdrop.
hall.block("Backdrop", (960, 280), (1920, 560), col("backwall"), False, -30, "BackWall")
hall.block("Backdrop", (960, 440), (1920, 64), col("backwall2"), False, -26, "Wainscot")
hall.block("Backdrop", (960, 409), (1920, 5), col("trim"), False, -25, "WainscotRail")
# The left half is double-height and open; the right half is under balcony.
for i, x in enumerate((300, 700)):
    hall.block("Backdrop", (x, 152), (104, 180), col("window"), False, -28, "Window%d" % i)
    hall.block("Backdrop", (x, 152), (10, 180), col("backwall"), False, -27, "Mullion%d" % i)
    hall.block("Backdrop", (x, 152), (104, 9), col("backwall"), False, -27, "Transom%d" % i)
    hall.block("Backdrop", (x, 462), (168, 8), col("lightpool"), False, -2, "Pool%d" % i)
for i, x in enumerate((1100, 1500)):
    hall.block("Backdrop", (x, 150), (96, 150), col("windowdim"), False, -28, "UpWindow%d" % i)
hall.block("Backdrop", (410, 240), (820, 11), col("backwall2"), False, -26, "Cornice")
hall.block("Backdrop", (960, 66), (1920, 22), col("backwall2"), False, -26, "CeilingBand")

# Structure.
hall.block("Structure", (960, 515), (1920, 90), col("structure"), True, 0, "Floor")
hall.block("Structure", (900, 466), (1100, 6), col("carpet"), False, -1, "Runner")
hall.block("Structure", (12, 280), (24, 560), col("structure"), True, 0, "WallL")
hall.block("Structure", (1908, 280), (24, 560), col("structure"), True, 0, "WallR")
hall.block("Structure", (960, 28), (1920, 56), col("structure"), True, 0, "Ceiling")
hall.block("Structure", (1370, 262), (1100, 24), col("structure2"), True, 0, "BalconyDeck")
hall.block("Structure", (1370, 276), (1100, 4), col("trim"), False, -1, "BalconyUnderlight")
hall.block("Structure", (812, 214), (16, 120), col("structure"), True, 0, "BalconyEdge")
for i in range(10):
    top = 470 - (i + 1) * 22
    h = 482 - top
    hall.block("Structure", (1600 + i * 26, top + h / 2.0), (26, h), col("structure2"), True, 0, "Step%d" % i)

# Props.
hall.block("Props", (560, 446), (26, 48), col("prop"), False, 1, "MarvinTorso")
hall.block("Props", (560, 416), (18, 16), col("prop"), False, 1, "MarvinHead")
hall.block("Props", (566, 468), (54, 6), col("blood"), False, 1, "MarvinBlood")
hall.block("Props", (760, 444), (34, 52), col("prop"), False, 1, "Terminal")
hall.block("Props", (760, 432), (24, 20), col("screen"), False, 2, "TerminalScreen")
hall.block("Props", (1150, 452), (170, 36), col("prop"), False, 1, "Reception")
hall.block("Props", (1640, 432), (86, 96), col("debris"), False, 3, "Debris")
hall.block("Props", (380, 448), (72, 44), col("fg2"), False, -1, "BasementMouth")
hall.block("Props", (960, 120), (110, 12), col("trim"), False, -3, "Chandelier")
hall.block("Props", (960, 96), (5, 60), col("backwall2"), False, -3, "ChandelierChain")

# Foreground occluders.
hall.block("Foreground", (430, 280), (28, 560), col("fg"), False, 10, "PillarA")
hall.block("Foreground", (1290, 280), (28, 560), col("fg"), False, 10, "PillarB")
hall.block("Foreground", (1050, 440), (42, 64), col("fg2"), False, 10, "StatuePlinth")
hall.block("Foreground", (1050, 392), (24, 42), col("fg2"), False, 10, "StatueFigure")
hall.block("Foreground", (1370, 232), (1100, 7), col("fg2"), False, 10, "BalconyRail")
for i in range(13):
    hall.block("Foreground", (850 + i * 84, 245), (6, 26), col("fg2"), False, 10, "Baluster%d" % i)

# Interactables.
hall.door("Doors", (200, GY), name="DoorWestOffice",
          target_room='"west_office"', target_spawn='"from_hall"', label='"West Office"')
hall.door("Doors", (1180, GY), name="Shutter", label='"Shutter"', locked="true",
          locked_message='"The shutter is barred from the far side."')
hall.door("Doors", (380, GY), name="BasementStair", label='"Stairs down"', locked="true",
          locked_message='"Padlocked. Not from this side."')
# Visible from the ground floor the whole time. That sightline is the point.
hall.door("Doors", (1000, BY), name="Door1F_A", label='"1F East"', locked="true",
          locked_message='"You can see it from here. You cannot reach it yet."')
hall.door("Doors", (1500, BY), name="Door1F_B", label='"1F Library"', locked="true",
          locked_message='"You can see it from here. You cannot reach it yet."')
hall.stairs("Doors", (1700, 440), (1870, BY), name="GrandStair",
            label='"Grand staircase"', blocked="true",
            blocked_message='"Collapsed masonry. The way up is blocked."')


# The double-height wall was a flat void in the first render. Panelling,
# sconces and a clock give the eye something to track while walking.
for i, x in enumerate((180, 420, 660, 900, 1140)):
    hall.block("Backdrop", (x, 330), (150, 108), col("backwall2"), False, -27, "Panel%d" % i)
    hall.block("Backdrop", (x, 330), (140, 98), col("backwall"), False, -26, "PanelIn%d" % i)
for i, x in enumerate((300, 540, 780, 1020)):
    hall.block("Backdrop", (x, 288), (9, 26), col("trim"), False, -25, "Sconce%d" % i)
    hall.block("Backdrop", (x, 276), (30, 30), col("sconceglow", 0.30), False, -25, "Glow%d" % i)
hall.block("Backdrop", (1200, 300), (66, 66), col("backwall2"), False, -26, "ClockFace")
hall.block("Backdrop", (1200, 300), (52, 52), col("trim", 0.55), False, -25, "ClockDial")

# Occluders that are pure black against a dark wall read as nothing. A thin
# lit edge is what makes the player register them as *in front*.
hall.block("Foreground", (445, 280), (5, 560), col("fgedge"), False, 11, "PillarAEdge")
hall.block("Foreground", (1305, 280), (5, 560), col("fgedge"), False, 11, "PillarBEdge")
hall.block("Foreground", (1050, 407), (46, 7), col("fgedge"), False, 11, "PlinthCap")

# Floor detail so the extra floor mass isn't dead space.
hall.block("Structure", (900, 486), (1100, 3), col("trim", 0.5), False, -1, "RunnerTrim")
for i in range(9):
    hall.block("Structure", (420 + i * 170, 500), (4, 28), col("backwall"), False, -1, "Tile%d" % i)

hall.marker("Spawns", (150, GY), "start")
hall.marker("Spawns", (200, GY), "from_west_office")

# ------------------------------------------------------------- west office --
OY = 300
office = Scene("WestOffice", "room", (0, 0, 900, 400))
office.block("Backdrop", (450, 200), (900, 400), col("backwall"), False, -30, "BackWall")
office.block("Backdrop", (450, 270), (900, 64), col("backwall2"), False, -26, "Wainscot")
office.block("Backdrop", (450, 239), (900, 5), col("trim"), False, -25, "WainscotRail")
for i, x in enumerate((150, 350, 830)):
    office.block("Backdrop", (x, 170), (140, 96), col("backwall2"), False, -27, "Panel%d" % i)
    office.block("Backdrop", (x, 170), (130, 86), col("backwall"), False, -26, "PanelIn%d" % i)
office.block("Backdrop", (620, 178), (150, 116), col("windowdim"), False, -28, "Window")
office.block("Backdrop", (620, 178), (9, 116), col("backwall"), False, -27, "Mullion")
office.block("Backdrop", (620, 294), (190, 8), col("lightpool"), False, -2, "Pool")
office.block("Backdrop", (250, 130), (9, 24), col("trim"), False, -25, "Sconce")
office.block("Backdrop", (250, 118), (28, 28), col("sconceglow", 0.3), False, -25, "Glow")
office.block("Backdrop", (450, 62), (900, 20), col("backwall2"), False, -26, "CeilingBand")
office.block("Structure", (450, 340), (900, 80), col("structure"), True, 0, "Floor")
office.block("Structure", (12, 200), (24, 400), col("structure"), True, 0, "WallL")
office.block("Structure", (888, 200), (24, 400), col("structure"), True, 0, "WallR")
office.block("Structure", (450, 26), (900, 52), col("structure"), True, 0, "Ceiling")
office.block("Structure", (430, 296), (420, 4), col("carpet"), False, -1, "Rug")
office.block("Props", (330, 276), (118, 48), col("prop"), False, 1, "Desk")
office.block("Props", (330, 246), (30, 14), col("screen"), False, 2, "DeskLamp")
office.block("Props", (296, 250), (34, 5), col("trim", 0.6), False, 2, "Papers")
office.block("Props", (520, 262), (46, 76), col("prop"), False, 1, "Cabinet")
office.block("Props", (520, 252), (38, 4), col("backwall"), False, 2, "CabinetSeam")
office.block("Props", (760, 268), (56, 64), col("prop"), False, 1, "Shelf")
# The crate was parked on the arrival spawn and hid the player on entry --
# a foreground occluder is only good when it isn't in front of the player.
office.block("Foreground", (700, 200), (26, 400), col("fg"), False, 10, "Pillar")
office.block("Foreground", (713, 200), (5, 400), col("fgedge"), False, 11, "PillarEdge")
office.block("Foreground", (430, 306), (66, 38), col("fg2"), False, 10, "Crate")
office.block("Foreground", (430, 288), (70, 6), col("fgedge"), False, 11, "CrateLid")
office.door("Doors", (120, OY), name="ToHall", target_room='"hall"',
            target_spawn='"from_west_office"', label='"Main Hall"')
office.door("Doors", (790, OY), name="ToCorridor", target_room='"west_corridor"',
            target_spawn='"from_office"', label='"West Corridor"')
office.marker("Spawns", (190, OY), "from_hall")
office.marker("Spawns", (720, OY), "from_corridor")

# ----------------------------------------------------------- west corridor --
corr = Scene("WestCorridor", "room", (0, 0, 1400, 400))
corr.block("Backdrop", (700, 200), (1400, 400), col("backwall"), False, -30, "BackWall")
corr.block("Backdrop", (700, 272), (1400, 60), col("backwall2"), False, -26, "Wainscot")
corr.block("Backdrop", (700, 243), (1400, 5), col("trim"), False, -25, "WainscotRail")
corr.block("Backdrop", (700, 60), (1400, 20), col("backwall2"), False, -26, "CeilingBand")
# The courtyard beyond the windows. Later this is a playable space, and the
# corridor windows are visible from down there — the same geometry, two views.
for i in range(5):
    x = 220 + i * 240
    corr.block("Backdrop", (x, 190), (150, 150), col("window"), False, -28, "Window%d" % i)
    corr.block("Backdrop", (x, 190), (10, 150), col("backwall"), False, -27, "Mullion%d" % i)
    corr.block("Backdrop", (x, 190), (150, 10), col("backwall"), False, -27, "Transom%d" % i)
    corr.block("Backdrop", (x, 296), (190, 8), col("lightpool"), False, -2, "Pool%d" % i)
corr.block("Structure", (700, 340), (1400, 80), col("structure"), True, 0, "Floor")
corr.block("Structure", (12, 200), (24, 400), col("structure"), True, 0, "WallL")
corr.block("Structure", (1388, 200), (24, 400), col("structure"), True, 0, "WallR")
corr.block("Structure", (700, 12), (1400, 24), col("structure"), True, 0, "Ceiling")
corr.block("Props", (980, 278), (70, 44), col("prop"), False, 1, "Bench")
corr.block("Props", (1150, 268), (44, 64), col("prop"), False, 1, "Locker")
for i in range(4):
    corr.block("Foreground", (173 + i * 340, 200), (5, 400), col("fgedge"), False, 11, "PillarEdge%d" % i)
for i in range(4):
    corr.block("Foreground", (160 + i * 340, 200), (26, 400), col("fg"), False, 10, "Pillar%d" % i)
corr.door("Doors", (110, OY), name="ToOffice", target_room='"west_office"',
          target_spawn='"from_corridor"', label='"West Office"')
corr.door("Doors", (1290, OY), name="ToDarkRoom", label='"Dark room"', locked="true",
          locked_message='"Something moved in there. Not yet."')
corr.marker("Spawns", (200, OY), "from_office")

for scene, path in ((hall, "scenes/rooms/hall.tscn"),
                    (office, "scenes/rooms/west_office.tscn"),
                    (corr, "scenes/rooms/west_corridor.tscn")):
    with open(path, "w") as fh:
        fh.write(scene.render())
    print("wrote", path)
