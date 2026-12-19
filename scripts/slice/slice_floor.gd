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
			"pits": [
				Rect2(880, 230, 220, 470),      # collapsed floor: dash across
			],
			"lights": [
				{"pos": Vector2(420, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.9, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 120},
				{"pos": Vector2(1480, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.9, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 120},
				{"pos": Vector2(1800, 625), "color": Color("3fc6d6"), "radius": 420, "energy": 1.2},   # bay sign by the door
				{"pos": Vector2(990, 700), "color": Color("3fc6d6"), "radius": 300, "energy": 0.6},    # glow from the shaft
			],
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
			"terminal": Vector2(1700, 420),    # hack point: unlocks the doors
			"lights": [
				{"pos": Vector2(480, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.9, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 120},
				{"pos": Vector2(1440, 330), "color": Color("ffb04a"), "radius": 1050, "energy": 1.9, "height": 260.0, "fixture": "wall_lamp", "fixture_y": 120},
				{"pos": Vector2(1700, 380), "color": Color("3fc6d6"), "radius": 380, "energy": 1.3},   # terminal screen
				{"pos": Vector2(960, 260), "color": Color("e0384a"), "radius": 420, "energy": 1.0},    # sealed exit
				{"pos": Vector2(120, 625), "color": Color("e0384a"), "radius": 520, "energy": 1.6, "when": "locked", "pulse": true},
			],
		},
	}
