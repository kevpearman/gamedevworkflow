class_name GbMinimap
extends Control

## Floor map in the corner (Tab: big). Rooms seen so far are filled, the
## current one is bright, doors are ticks, the runner is a dot. For the
## greybox every room is drawn, unvisited ones as outlines.

var main: Node
var big := false

func _init(m: Node = null) -> void:
	main = m
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _bounds() -> Rect2:
	var b := Rect2()
	var first := true
	for r: GbRoom in main.rooms.values():
		b = r.rect() if first else b.merge(r.rect())
		first = false
	return b

func _draw() -> void:
	var b := _bounds()
	var w := 1700.0 if big else 420.0
	var k := w / b.size.x
	var h := b.size.y * k
	var at := Vector2((1920 - w) / 2.0, 140) if big else Vector2(1920 - w - 20, 110)
	draw_rect(Rect2(at - Vector2(10, 10), Vector2(w + 20, h + 20)), Color(0, 0, 0, 0.6))
	for r: GbRoom in main.rooms.values():
		var rr := Rect2(at + (r.rect().position - b.position) * k, r.size * k)
		var band: Color = GbFloor.AREA.get(r.data.get("area", "freight"), Color.WHITE)
		if r == main.room:
			draw_rect(rr, band * Color(1, 1, 1, 0.55))
		elif r.visited:
			draw_rect(rr, band * Color(1, 1, 1, 0.22))
		draw_rect(rr, band * Color(1, 1, 1, 0.8), false, 2.0)
		if big:
			GbRoomFloor.label(self, rr, r.title(), Color(1, 1, 1, 0.85), 18)
		for i in r.doors.size():
			var dr := r.door_rect(r.doors[i])
			var c := Color("e0384a") if r.door_shut(i) else Color("3fd8e0")
			draw_rect(Rect2(at + (r.origin() + dr.position - b.position) * k, (dr.size * k).max(Vector2(3, 3))), c)
	draw_circle(at + (main.player.global_position - b.position) * k, 5.0 if big else 3.5, Color.WHITE)
