class_name SliceRoom
extends Node2D

## One screen-sized room (1920x1080), built from plain data so tests and the
## future room generator read the same thing. Placeholder art is drawn in code.
##
## Pieces:
##   walls    solid, block movement and (later) bullets
##   low      railings / low cover: block walking, dash skims over them
##   pits     holes: walking in drops you, dash crosses them

const SIZE := Vector2(1920, 1080)
const WALL := 60.0
## The back (north) wall is drawn as a tall face, 3/4-view style, so the
## player's head never goes above the screen: feet stop ~WALL_TOP down.
const WALL_TOP := 230.0

## Layout of the movement test room. Rects are x, y, w, h in room pixels.
const TEST_ROOM := {
	"title": "Movement test",
	"spawn": Vector2(300, 560),
	"walls": [
		Rect2(1400, 360, 140, 140),     # crates: future cover
		Rect2(1560, 640, 140, 180),
	],
	"low": [
		Rect2(970, 700, 40, 320),       # railing closing the lower walkway: vault it
	],
	"pits": [
		Rect2(880, 230, 220, 470),      # collapsed floor: dash across
	],
}

var data: Dictionary

func _init(d: Dictionary = TEST_ROOM) -> void:
	data = d

func _ready() -> void:
	var border := [
		Rect2(0, 0, SIZE.x, WALL_TOP), Rect2(0, SIZE.y - WALL, SIZE.x, WALL),
		Rect2(0, 0, WALL, SIZE.y), Rect2(SIZE.x - WALL, 0, WALL, SIZE.y),
	]
	for r: Rect2 in border + data.walls:
		_body(r, 1)
	for r: Rect2 in data.low:
		_body(r, 8)
	for r: Rect2 in data.pits:
		add_child(Pit.new(r))

func _body(r: Rect2, layer: int) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	b.position = r.get_center()
	var s := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	s.shape = rs
	b.add_child(s)
	add_child(b)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("1c1e26"))
	for x in range(0, int(SIZE.x), 120):
		draw_line(Vector2(x, 0), Vector2(x, SIZE.y), Color("252833"), 2.0)
	for y in range(0, int(SIZE.y), 120):
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), Color("252833"), 2.0)
	for r: Rect2 in data.pits:
		draw_rect(r, Color("050508"))
		draw_rect(r, Color("3fd8e0", 0.5), false, 3.0)
	for r: Rect2 in data.low:
		draw_rect(r, Color("5a4a32"))
		var y := r.position.y
		while y < r.end.y:
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, minf(y + 20, r.end.y)), Color("e8a33d"), 6.0)
			y += 40.0
	for r: Rect2 in data.walls:
		draw_rect(r, Color("4b4f5c"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 18)), Color("6b7080"))
	draw_rect(Rect2(0, 0, SIZE.x, WALL_TOP), Color("2e313c"))
	draw_rect(Rect2(0, WALL_TOP - 24, SIZE.x, 24), Color("3a3e4a"))   # skirting
	draw_rect(Rect2(0, SIZE.y - WALL, SIZE.x, WALL), Color("2e313c"))
	draw_rect(Rect2(0, 0, WALL, SIZE.y), Color("2e313c"))
	draw_rect(Rect2(SIZE.x - WALL, 0, WALL, SIZE.y), Color("2e313c"))
