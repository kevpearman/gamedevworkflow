class_name GbBlock
extends Node2D

## A placeholder prop: a labelled box in 3/4 view. Its node sits at the
## footprint's bottom edge so it y-sorts against characters by their feet.
## Goes see-through while the runner stands behind it.

const COL := {
	"solid": Color("5d6475"), "glass": Color(0.55, 0.85, 0.95, 0.25),
	"fence": Color(0.75, 0.78, 0.82, 0.35), "low": Color("8a6a3a"),
}

var b: Dictionary
var r: Rect2          # footprint, local to this node (bottom edge at y = 0)
var h: float
var _player: Node2D

func _init(block: Dictionary = {}) -> void:
	b = block
	if b.is_empty():
		return
	var fr: Rect2 = b.r
	position = Vector2(fr.position.x, fr.end.y)
	r = Rect2(0, -fr.size.y, fr.size.x, fr.size.y)
	h = b.h

## Drawn area: footprint plus the raised top face.
func drawn() -> Rect2:
	return Rect2(r.position.x, r.position.y - h, r.size.x, r.size.y + h)

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	var p := _player.global_position - global_position
	# Behind it: feet above the footprint's bottom edge but inside the drawn
	# box, or the head (about 190 px up) inside it.
	var hidden := p.y < 0.0 and (drawn().has_point(p) or drawn().has_point(p + Vector2(0, -150)))
	modulate.a = 0.35 if hidden and b.k == "solid" else 1.0

func _draw() -> void:
	var c: Color = COL.get(b.k, Color.MAGENTA)
	var top := Rect2(r.position + Vector2(0, -h), r.size)
	var front := Rect2(Vector2(0, -h), Vector2(r.size.x, h))
	if b.k == "glass" or b.k == "fence":
		draw_rect(Rect2(top.position, Vector2(r.size.x, r.size.y + h)), c)
		draw_rect(top, c.lightened(0.3), false, 2.0)
		if b.k == "fence":
			var x := 0.0
			while x < r.size.x + h:
				draw_line(Vector2(x, -h - r.size.y), Vector2(x - h, -r.size.y), Color(1, 1, 1, 0.18), 1.0)
				x += 18.0
	else:
		draw_rect(Rect2(r.position, r.size), Color(0, 0, 0, 0.35))   # shadow
		draw_rect(front, c.darkened(0.35))
		draw_rect(top, c)
		draw_rect(top, c.lightened(0.35), false, 2.0)
	var t: String = b.get("t", "")
	if t != "":
		GbRoomFloor.label(self, top, t, Color(1, 1, 1, 0.92), 20)
