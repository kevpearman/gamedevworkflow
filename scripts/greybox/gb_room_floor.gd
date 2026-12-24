class_name GbRoomFloor
extends Node2D

## Draws a greybox room's floor, walls, doors, floor paint, conveyors, pits and
## wall-mounted points. Sits under the y-sorted props and characters.

var room: GbRoom

const FLOOR := Color("23262f")
const GRID := Color("2b2f3a")
const GRID5 := Color("343947")
const WALLC := Color("3a3e4a")
const WALL_FACE := Color("2e313c")
const CYAN := Color("3fd8e0")
const AMBER := Color("e8a33d")
const RED := Color("e0384a")

func _init(r: GbRoom = null) -> void:
	room = r
	z_index = -5

## Centred multi-line text inside `r`, shrunk to fit.
static func label(ci: CanvasItem, r: Rect2, text: String, col: Color, size: int) -> void:
	var font := ThemeDB.fallback_font
	var lines := text.split("\n")
	var fs := size
	for i in 4:
		var widest := 0.0
		for ln in lines:
			widest = maxf(widest, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if widest <= r.size.x - 6 or fs <= 11:
			break
		fs = maxi(11, int(fs * (r.size.x - 6) / widest))
	var lh := fs * 1.15
	var y0 := r.get_center().y - lh * lines.size() / 2.0 + fs * 0.85
	for i in lines.size():
		var w := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(r.get_center().x - w / 2.0, y0 + i * lh)
		ci.draw_string(font, p + Vector2(1, 1), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6))
		ci.draw_string(font, p, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _draw() -> void:
	var S := room.size
	var d := room.data
	var band: Color = GbFloor.AREA.get(d.get("area", "freight"), AMBER)
	draw_rect(Rect2(Vector2.ZERO, S), FLOOR)
	# Metre grid, stronger every 5 m, so sizes can be judged by eye.
	var m := GbFloor.M
	var i := 0
	var x := 0.0
	while x < S.x:
		draw_line(Vector2(x, 0), Vector2(x, S.y), GRID5 if i % 5 == 0 else GRID, 1.0)
		x += m
		i += 1
	i = 0
	var y := GbRoom.WALL_TOP
	while y < S.y:
		draw_line(Vector2(0, y), Vector2(S.x, y), GRID5 if i % 5 == 0 else GRID, 1.0)
		y += m
		i += 1
	for b in d.get("blocks", []):
		match b.k:
			"mark": _mark(b)
			"conv": _conveyor(b.r, b.t)
			"pit":
				draw_rect(b.r, Color("050508"))
				draw_rect(b.r, CYAN * Color(1, 1, 1, 0.5), false, 3.0)
				label(self, b.r, b.t, CYAN, 18)
	# Walls: back wall as a tall face with the area colour band.
	for r: Rect2 in room.border_pieces():
		draw_rect(r, WALLC)
		if r.position.y == 0 and r.size.y == GbRoom.WALL_TOP:
			draw_rect(r, WALL_FACE)
			draw_rect(Rect2(r.position.x, 120, r.size.x, 34), band * Color(1, 1, 1, 0.8))
			draw_rect(Rect2(r.position.x, GbRoom.WALL_TOP - 20, r.size.x, 20), WALLC)
	if d.has("sign"):
		label(self, Rect2(S.x / 2 - 600, 30, 1200, 80), d.sign, band, 52)
	for wd in d.get("wall_doors", []):
		_wall_door(wd)
	for k in room.doors.size():
		var dr := room.door_rect(room.doors[k])
		if room.door_shut(k):
			var sealed: bool = room.doors[k].get("sealed", false)
			draw_rect(dr, Color("7a2a2a") if sealed else Color("8a6a2a"))
			var n := int(maxf(dr.size.x, dr.size.y) / 30.0)
			for j in n:
				if dr.size.x > dr.size.y:
					draw_line(Vector2(dr.position.x + j * 30, dr.position.y), Vector2(dr.position.x + j * 30, dr.end.y), Color(0, 0, 0, 0.35), 4.0)
				else:
					draw_line(Vector2(dr.position.x, dr.position.y + j * 30), Vector2(dr.end.x, dr.position.y + j * 30), Color(0, 0, 0, 0.35), 4.0)
		else:
			draw_rect(dr, Color("14151b"))
			draw_rect(dr, CYAN * Color(1, 1, 1, 0.35), false, 3.0)
		var t: String = room.doors[k].get("t", "")
		if t != "":
			_door_caption(dr, room.doors[k].side, t)
	for p in d.get("points", []):
		_point(p)
	if d.has("exit"):
		var z: Rect2 = d.exit.zone
		draw_rect(z, Color(0.3, 1.0, 0.5, 0.10))
		draw_rect(z, Color(0.3, 1.0, 0.5, 0.7), false, 3.0)
	for e in d.get("entries", {}):
		var p: Vector2 = d.entries[e]
		draw_circle(p, 46, Color(0.3, 1.0, 0.5, 0.15))
		draw_arc(p, 46, 0, TAU, 32, Color(0.3, 1.0, 0.5, 0.7), 3.0)
		label(self, Rect2(p + Vector2(-120, 50), Vector2(240, 30)), "ENTRY: " + GbFloor.ENTRIES[e].title.to_upper(), Color(0.5, 1.0, 0.6), 18)

func _door_caption(dr: Rect2, side: String, t: String) -> void:
	var r := Rect2(dr.get_center() - Vector2(160, 14), Vector2(320, 28))
	match side:
		"north": r.position.y = dr.end.y - 60
		"south": r.position.y = dr.position.y - 34
		"west":
			r.position.x = dr.end.x + 4
			r.position.y = dr.end.y + 4
		"east":
			r.position.x = dr.position.x - 324
			r.position.y = dr.end.y + 4
	label(self, r, t, Color(1, 1, 1, 0.75), 18)

func _wall_door(wd: Dictionary) -> void:
	var r := room.door_rect(wd)
	match wd.style:
		"lorry":
			draw_rect(r, Color("0b0c10"))
			draw_rect(r, AMBER, false, 3.0)
		"vent":
			draw_rect(r, Color("15171d"))
			for j in range(int(r.position.x) + 10, int(r.end.x), 20):
				draw_line(Vector2(j, r.position.y + 8), Vector2(j, r.end.y - 8), Color("555b68"), 4.0)
		"lift":
			draw_rect(r, Color("6c7282"))
			draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), Color("2a2d36"), 4.0)
		"fire":
			draw_rect(r, Color("8a2a2a"))
		_:
			draw_rect(r, Color("5a4a3a"))
			var n := int(maxf(r.size.x, r.size.y) / 24.0)
			for j in n:
				if r.size.x > r.size.y:
					draw_line(Vector2(r.position.x + j * 24, r.position.y), Vector2(r.position.x + j * 24, r.end.y), Color(0, 0, 0, 0.3), 3.0)
				else:
					draw_line(Vector2(r.position.x, r.position.y + j * 24), Vector2(r.end.x, r.position.y + j * 24), Color(0, 0, 0, 0.3), 3.0)
	_door_caption(r, wd.side, wd.t)

func _mark(b: Dictionary) -> void:
	var r: Rect2 = b.r
	match b.get("style", ""):
		"lane":
			draw_rect(r, Color(0.9, 0.65, 0.25, 0.05))
			draw_rect(r, AMBER * Color(1, 1, 1, 0.45), false, 4.0)
			label(self, Rect2(r.position.x, r.position.y, minf(r.size.x, 700), r.size.y), b.t, AMBER * Color(1, 1, 1, 0.45), 30)
		"bay":
			draw_rect(r, Color(1, 1, 1, 0.5), false, 3.0)
			label(self, Rect2(r.position.x, r.end.y - 40, r.size.x, 36), b.t, Color(1, 1, 1, 0.5), 24)
		"room":
			draw_rect(r, Color(1, 1, 1, 0.03))
			label(self, Rect2(r.position.x, r.end.y - 50, r.size.x, 40), b.t, Color(1, 1, 1, 0.35), 26)
		"plate":
			draw_rect(r, Color("3a3d45"))
			draw_rect(r, Color("5a5e6a"), false, 2.0)
			label(self, r, b.t, Color(1, 1, 1, 0.6), 18)
		"stairs":
			draw_rect(r, Color("30343f"))
			var horiz := r.size.x > r.size.y
			var n := 0
			var s := 0.0
			var len := r.size.x if horiz else r.size.y
			while s < len:
				if horiz:
					draw_line(Vector2(r.position.x + s, r.position.y), Vector2(r.position.x + s, r.end.y), Color("4a4f5c"), 3.0)
				else:
					draw_line(Vector2(r.position.x, r.position.y + s), Vector2(r.end.x, r.position.y + s), Color("4a4f5c"), 3.0)
				s += 30.0
				n += 1
			label(self, r, b.t, Color(0.7, 0.85, 1.0, 0.8), 20)
		"hazard":
			draw_rect(r, Color("2e2f33"))
			var s := 0.0
			while s < r.size.x:
				draw_line(Vector2(r.position.x + s, r.position.y), Vector2(r.position.x + s + 30, r.position.y + 40), AMBER, 8.0)
				draw_line(Vector2(r.position.x + s, r.end.y - 40), Vector2(r.position.x + s + 30, r.end.y), AMBER, 8.0)
				s += 60.0
			label(self, r, b.t, AMBER, 34)
		_:
			draw_rect(r, Color(1, 1, 1, 0.3), false, 2.0)
			label(self, r, b.t, Color(1, 1, 1, 0.5), 20)

func _conveyor(r: Rect2, t: String) -> void:
	draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, Color("2f3a33"))
	draw_rect(r, Color("5f7a66"), false, 3.0)
	var horiz := r.size.x >= r.size.y
	var s := 20.0
	var len := r.size.x if horiz else r.size.y
	while s < len:
		if horiz:
			draw_line(Vector2(r.position.x + s, r.position.y + 6), Vector2(r.position.x + s, r.end.y - 6), Color("3f4d44"), 3.0)
		else:
			draw_line(Vector2(r.position.x + 6, r.position.y + s), Vector2(r.end.x - 6, r.position.y + s), Color("3f4d44"), 3.0)
		s += 26.0
	label(self, r, t, Color(0.7, 1.0, 0.8, 0.8), 20)

func _point(p: Dictionary) -> void:
	var c := Color("8a90a0")
	var pos: Vector2 = p.p
	match p.k:
		"terminal":
			var live: bool = not (p.hack and room.cleared and room.data.get("kind", "") == "combat")
			c = CYAN if live else Color("4ad07a")
			draw_rect(Rect2(pos + Vector2(-26, -34), Vector2(52, 40)), Color("2a2d36"))
			draw_rect(Rect2(pos + Vector2(-20, -28), Vector2(40, 24)), c)
		"panel":
			c = Color("c8b060")
			draw_rect(Rect2(pos + Vector2(-14, -18), Vector2(28, 30)), c)
		"alarm":
			c = RED
			draw_rect(Rect2(pos + Vector2(-18, -18), Vector2(36, 36)), c)
			draw_circle(pos, 9, Color("ffd0d0"))
		"reader":
			c = CYAN
			draw_rect(Rect2(pos + Vector2(-10, -16), Vector2(20, 30)), c)
		"camera":
			c = RED * Color(1, 1, 1, 0.8)
			draw_circle(pos, 12, c)
			var to := (room.size / 2.0 - pos).normalized()
			draw_colored_polygon(PackedVector2Array([pos, pos + to.rotated(0.35) * 260, pos + to.rotated(-0.35) * 260]), Color(1, 0.2, 0.2, 0.05))
		"note":
			c = Color(1, 1, 1, 0.55)
			draw_circle(pos, 6, c)
	var t: String = p.t
	if p.k == "camera":
		return
	var w := 220.0
	label(self, Rect2(pos + Vector2(-w / 2, 12), Vector2(w, 24 * t.count("\n") + 26)), t, c.lightened(0.2), 17)
