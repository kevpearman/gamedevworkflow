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
				Rect2(1400, 360, 140, 140),     # crates
				Rect2(1500, 760, 140, 180),
			],
			"low": [
				Rect2(970, 700, 40, 320),       # railing closing the lower walkway: vault it
			],
			"skins": {"walls": ["crate", "crate_stack"], "low": ["railing"]},
			"pits": [
				Rect2(880, 230, 220, 470),      # collapsed floor: dash across
			],
			"lights": [
				{"pos": Vector2(420, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1480, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1800, 625), "color": Color("3fc6d6"), "radius": 420, "energy": 1.2},   # bay sign by the door
				{"pos": Vector2(990, 700), "color": Color("3fc6d6"), "radius": 300, "energy": 0.6},    # glow from the shaft
			],
			"signs": [
				{"text": "LOADING BAY 03", "pos": Vector2(960, 80), "color": Color("3fc6d6"), "width": 460, "size": 54},
			],
			"atmos": {
				"steam": [Vector2(300, 900)],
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
				Rect2(420, 330, 120, 120),      # crate stacks: cover
				Rect2(1380, 330, 120, 120),
				Rect2(420, 760, 120, 120),
				Rect2(1380, 760, 120, 120),
			],
			"low": [
				Rect2(760, 560, 400, 40),       # low counter mid-room: vault or go round
			],
			"skins": {"walls": ["crate", "crate_stack", "crate_stack", "crate"], "low": ["counter"], "terminal": "terminal_security"},
			"terminal": Vector2(1700, 420),    # hack point: unlocks the doors
			"lights": [
				{"pos": Vector2(480, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1440, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.55, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 135},
				{"pos": Vector2(1700, 380), "color": Color("3fc6d6"), "radius": 380, "energy": 1.3},   # terminal screen
				{"pos": Vector2(960, 260), "color": Color("e0384a"), "radius": 420, "energy": 1.0},    # sealed exit
				{"pos": Vector2(120, 625), "color": Color("e0384a"), "radius": 520, "energy": 1.6, "when": "locked", "pulse": true},
			],
			"signs": [
				{"text": "STORAGE B", "pos": Vector2(670, 80), "color": Color("f2b866"), "width": 260, "size": 44},
				{"text": "AUTHORISED ONLY", "pos": Vector2(1270, 80), "color": Color("e0384a"), "width": 300, "size": 30},
			],
			"atmos": {
				"steam": [Vector2(1600, 940)],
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
