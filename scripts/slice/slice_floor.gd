class_name SliceFloor
extends RefCounted

## The slice's floor plan: rooms by id, each at a grid cell, joined by doors.
## Hand-written now; the floor generator (ROOMS.md) will emit the same shape.

const START := "dock"

static func rooms() -> Dictionary:
	return {
		"dock": {
			"title": "Loading dock",
			"kind": "entry",
			"cell": Vector2i(0, 0),
			"spawn": Vector2(300, 560),
			"doors": [{"side": "east", "to": "storage"}],
			"walls": [
				Rect2(1407, 371, 125, 118),     # crates
				Rect2(1509, 783, 122, 135),
				Rect2(110, 890, 414, 105),      # parked forklift
				Rect2(70, 233, 200, 96),        # pallet of drums in the corner
			],
			"low": [
				Rect2(958, 704, 63, 312),       # railing closing the lower walkway: vault it
			],
			"skins": {"walls": [{"model": "crate", "yaw": 90.0}, {"model": "crate_stack", "yaw": 90.0}, {"model": "forklift", "yaw": 90.0}, {"model": "drums", "yaw": 0.0}], "low": [{"model": "railing", "yaw": 90.0}]},
			"wall_props": [{"model": "electrical_box", "x": 1700, "row": 140}, {"model": "pipes", "x": 600, "row": 120}],
			"pits": [
				Rect2(880, 230, 220, 470),      # collapsed floor: dash across
			],
			"lights": [
				{"pos": Vector2(420, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 140.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1250, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 140.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1800, 625), "color": Color("3fc6d6"), "radius": 420, "energy": 1.2},   # bay sign by the door
				{"pos": Vector2(990, 700), "color": Color("3fc6d6"), "radius": 300, "energy": 0.6},    # glow from the shaft
			],
			"signs": [
				{"text": "LOADING BAY 03", "pos": Vector2(960, 80), "color": Color("3fc6d6"), "width": 460, "size": 54},
			],
			"atmos": {
				"steam": [Vector2(700, 960)],
				"cables": [[Vector2(1700, 236), Vector2(1830, 560), 60.0], [Vector2(560, 236), Vector2(380, 470), -50.0]],
				"puddles": [Rect2(560, 760, 260, 120), Rect2(1240, 560, 180, 90)],
				"flicker": 1,
				"markings": [
					{"kind": "stripes", "rect": Rect2(1700, 470, 140, 40)},
					{"kind": "stripes", "rect": Rect2(1700, 780, 140, 40)},
					{"kind": "text", "pos": Vector2(330, 680), "text": "BAY 03", "size": 170},
					{"kind": "line", "from": Vector2(1160, 625), "to": Vector2(1690, 625)},
				],
			},
		},
		"storage": {
			"title": "Storage bay",
			"kind": "combat",
			"cell": Vector2i(1, 0),
			"doors": [
				{"side": "west", "to": "dock"},
				{"side": "north", "to": "exit", "sealed": true},   # needs a keycard (later)
			],
			"walls": [
				Rect2(418, 331, 125, 118),      # crate stacks: cover
				Rect2(1379, 323, 122, 135),
				Rect2(419, 753, 122, 135),
				Rect2(1180, 760, 125, 118),
				Rect2(150, 232, 112, 43),       # vending machine against the back wall
			],
			"low": [
				Rect2(719, 544, 483, 72),       # low counter mid-room: vault or go round
				Rect2(1500, 900, 160, 75),      # junk pile: vault it
			],
			"skins": {"walls": [{"model": "crate", "yaw": 90.0}, {"model": "crate_stack", "yaw": 90.0}, {"model": "crate_stack", "yaw": 90.0}, {"model": "crate", "yaw": 90.0}, {"model": "vending", "yaw": 0.0}], "low": [{"model": "counter", "yaw": 0.0}, {"model": "junk_pile", "yaw": 0.0}], "terminal": "terminal_security"},
			"wall_props": [{"model": "junction_box", "x": 1650, "row": 140}],
			"enemies": [
				{"kind": "guard", "pos": Vector2(1000, 360)},
				{"kind": "guard", "pos": Vector2(1500, 650)},
				{"kind": "guard", "pos": Vector2(850, 880)},
			],
			"terminal": Vector2(1760, 314),    # door-control terminal against the back wall, wired to the junction box
			"lights": [
				{"pos": Vector2(290, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 140.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1560, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 140.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1760, 290), "color": Color("3fc6d6"), "radius": 380, "energy": 1.3},   # terminal screen
				{"pos": Vector2(206, 300), "color": Color("4fd8e8"), "radius": 460, "energy": 1.1, "height": 60.0},   # vending machine glow
				{"pos": Vector2(960, 260), "color": Color("e0384a"), "radius": 420, "energy": 1.0},    # sealed exit
				{"pos": Vector2(900, 700), "color": Color("6a86c8"), "radius": 760, "energy": 0.55, "height": 220.0},   # cold fill from the skylight
				{"pos": Vector2(120, 625), "color": Color("e0384a"), "radius": 520, "energy": 1.6, "when": "locked", "pulse": true},
			],
			"signs": [
				{"text": "STORAGE B", "pos": Vector2(640, 80), "color": Color("f2b866"), "width": 250, "size": 40},
				{"text": "AUTHORISED ONLY", "pos": Vector2(1270, 80), "color": Color("e0384a"), "width": 300, "size": 30},
			],
			"atmos": {
				"steam": [Vector2(1780, 980)],
				"cables": [[Vector2(1730, 300), Vector2(1660, 238), 18.0], [Vector2(980, 616), Vector2(1080, 820), 45.0]],
				"puddles": [Rect2(700, 820, 300, 130)],
				"flicker": 0,
				"markings": [
					{"kind": "stripes", "rect": Rect2(840, 240, 240, 40)},
					{"kind": "text", "pos": Vector2(700, 780), "text": "STORAGE B", "size": 120},
					{"kind": "line", "from": Vector2(100, 520), "to": Vector2(380, 520)},
					{"kind": "line", "from": Vector2(100, 730), "to": Vector2(380, 730)},
				],
			},
		},
	}
