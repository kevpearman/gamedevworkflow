class_name GbUpper
extends Node2D

## Upper level (catwalks, the line-control cabin): drawn translucent over
## everything. No collision; the runner walks underneath for now.

var b: Dictionary

func _init(block: Dictionary = {}) -> void:
	b = block
	z_index = 4

func _draw() -> void:
	var r: Rect2 = b.r
	draw_rect(r, Color(0.35, 0.55, 0.95, 0.16))
	draw_rect(r, Color(0.45, 0.65, 1.0, 0.7), false, 3.0)
	var x := r.position.x
	while x < r.end.x:
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0.45, 0.65, 1.0, 0.12), 2.0)
		x += 40.0
	GbRoomFloor.label(self, r, b.t, Color(0.7, 0.85, 1.0, 0.95), 22)
