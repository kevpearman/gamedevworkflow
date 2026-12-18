class_name RoomsData
extends RefCounted

## The room graph, with every room placed in real building coordinates.
##
## This is the piece that makes the design verifiable. Rooms have a floorplan
## position and a footprint, doors name their destination, and a test can then
## ask questions no playtest would reliably catch: is every room reachable, do
## any two rooms overlap in the building, is a door two-way when it should be?

## origin is the room's top-left in building space. floor: 0 = ground, 1 = 1F.
const ROOMS := {
	"hall": {
		"title": "Main Hall",
		"scene": "res://scenes/rooms/hall.tscn",
		"floor": 0,
		"origin": Vector2(0, 0),
		"footprint": Vector2(1920, 560),
	},
	"west_office": {
		"title": "West Office",
		"scene": "res://scenes/rooms/west_office.tscn",
		"floor": 0,
		"origin": Vector2(-980, 120),
		"footprint": Vector2(900, 400),
	},
	"west_corridor": {
		"title": "West Corridor",
		"scene": "res://scenes/rooms/west_corridor.tscn",
		"floor": 0,
		"origin": Vector2(-1300, 700),
		"footprint": Vector2(1400, 400),
	},
}

## kind: "door" cuts to black, "seam" would be continuous. The field exists
## from day one so the two transition classes live in the data, not in code.
const EDGES := [
	{"from": "hall", "to": "west_office", "spawn": "from_hall", "kind": "door", "locked": false},
	{"from": "west_office", "to": "hall", "spawn": "from_west_office", "kind": "door", "locked": false},
	{"from": "west_office", "to": "west_corridor", "spawn": "from_office", "kind": "door", "locked": false},
	{"from": "west_corridor", "to": "west_office", "spawn": "from_corridor", "kind": "door", "locked": false},
]

static func reachable_from(start: String) -> Dictionary:
	var seen := {start: true}
	var queue: Array[String] = [start]
	while not queue.is_empty():
		var here: String = queue.pop_front()
		for edge in EDGES:
			if edge["from"] == here and not edge["locked"] and not seen.has(edge["to"]):
				seen[edge["to"]] = true
				queue.append(edge["to"])
	return seen
