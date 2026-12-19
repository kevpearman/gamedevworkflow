class_name SliceAtmosphere
extends Node2D

## Layer 4: atmosphere for one room, all generated in code (no assets).
## Light beams + dust under wall lamps, steam vents, puddles that catch the
## 2D lights (specular), grime and painted floor markings, lamp flicker.
## Reads the room's "lights" and "atmos" data (SliceFloor).

var room: SliceRoom
var _flicker: PointLight2D
var _flicker_base := 1.0
var _flicker_t := 0.0
var _rng := RandomNumberGenerator.new()
var _term_halo: Sprite2D

func _init(r: SliceRoom = null) -> void:
	room = r

func _ready() -> void:
	z_index = -8                  # over the baked floor, under props and player
	_rng.seed = hash(room.id)
	var atmos: Dictionary = room.data.get("atmos", {})
	for l in room.data.get("lights", []):
		if l.get("fixture", "") == "wall_lamp":
			_beam(l)
	_glows()
	_wall_rims()
	for r: Rect2 in room.data.get("walls", []) + room.data.get("low", []):
		_contact(r)
	if room.data.has("terminal"):
		var tp: Vector2 = room.data.terminal
		_contact(Rect2(tp.x - 44, tp.y - 78, 88, 78))
	for p in atmos.get("steam", []):
		_steam(p)
	for r in atmos.get("puddles", []):
		_puddle(r)
	var fi: int = atmos.get("flicker", -1)
	if fi >= 0 and fi < room._lights.size():
		_flicker = room._lights[fi]
		_flicker_base = _flicker.energy

func _add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m

func _soft_dot(size: int) -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	t.gradient = g
	return t

## Fake bloom: soft additive halos on everything that emits light (lamp
## tubes, signs, the terminal screen, the sealed door), so they read as lit
## sources instead of flat bright shapes. Cheap stand-in for a glow pass.
func _glows() -> void:
	for l in room.data.get("lights", []):
		if l.get("fixture", "") == "wall_lamp":
			var y := float(l.get("fixture_y", 120)) + 8.0
			_halo(Vector2(l.pos.x, y), Vector2(260, 90), l.color, 0.55)
			_halo(Vector2(l.pos.x, y), Vector2(110, 34), l.color.lightened(0.5), 0.6)
	for sg in room.data.get("signs", []):
		var w := float(sg.get("width", 360))
		_halo(sg.pos, Vector2(w * 1.5, 150), sg.color, 0.32)
	if room.data.has("terminal"):
		var t: Vector2 = room.data.terminal
		_term_halo = _halo(t + Vector2(0, -110), Vector2(150, 120), Color("3fc6d6"), 0.45)
	for d in room.data.get("doors", []):
		if d.get("sealed", false):
			var g := SliceRoom.door_rect(d.side)
			_halo(g.get_center() + Vector2(0, 20), Vector2(g.size.x * 1.4, 160), Color("e0384a"), 0.3)

func _halo(p: Vector2, size: Vector2, c: Color, a: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _soft_dot(128)
	sp.position = p
	sp.scale = size / 128.0
	sp.modulate = Color(c, a)
	sp.material = _add_mat()
	sp.z_index = 4
	sp.z_as_relative = false
	add_child(sp)
	return sp

## A soft cone of light falling from a wall lamp onto the floor, with dust.
func _beam(l: Dictionary) -> void:
	var x: float = l.pos.x
	var top := float(l.get("fixture_y", 120)) + 14.0
	# The cone lies on the floor under the props (they occlude it, so it no
	# longer washes over crates and machines), with soft sides: bright down
	# the middle, fading to nothing at the edges and with distance.
	var beam := Polygon2D.new()
	beam.polygon = PackedVector2Array([
		Vector2(x - 40, top), Vector2(x, top), Vector2(x + 40, top),
		Vector2(x + 300, 760), Vector2(x, 760), Vector2(x - 300, 760)])
	var c: Color = l.color
	beam.vertex_colors = PackedColorArray([
		Color(c, 0.0), Color(c, 0.17), Color(c, 0.0),
		Color(c, 0.0), Color(c, 0.03), Color(c, 0.0)])
	beam.polygons = [PackedInt32Array([0, 1, 4, 5]), PackedInt32Array([1, 2, 3, 4])]
	beam.material = _add_mat()
	add_child(beam)                # z inherits the atmosphere layer: floor, under props
	var dust := CPUParticles2D.new()
	dust.position = Vector2(x, 440)
	dust.amount = 26
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(170, 280)
	dust.direction = Vector2(0.3, 1)
	dust.spread = 60.0
	dust.gravity = Vector2(0, 4)
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 12.0
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.5
	dust.texture = _soft_dot(8)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(c, 0.0))
	ramp.add_point(0.3, Color(c.lightened(0.2), 0.32))
	ramp.set_color(1, Color(c, 0.0))
	dust.color_ramp = ramp
	dust.material = _add_mat()
	dust.z_index = 6
	dust.z_as_relative = false
	add_child(dust)

func _steam(p: Vector2) -> void:
	var s := CPUParticles2D.new()
	s.position = p
	s.amount = 10
	s.lifetime = 3.2
	s.preprocess = 3.2
	s.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	s.emission_rect_extents = Vector2(30, 8)
	s.direction = Vector2(0.15, -1)
	s.spread = 14.0
	s.gravity = Vector2(6, -12)
	s.initial_velocity_min = 40.0
	s.initial_velocity_max = 75.0
	s.scale_amount_min = 3.0
	s.scale_amount_max = 5.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.2))
	s.scale_amount_curve = curve
	s.texture = _soft_dot(32)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.42, 0.44, 0.52, 0.0))
	ramp.add_point(0.15, Color(0.42, 0.44, 0.52, 0.045))
	ramp.set_color(1, Color(0.42, 0.44, 0.52, 0.0))
	s.color_ramp = ramp
	# Unshaded: lamps would otherwise blow the overlapping puffs out to white.
	var sm := CanvasItemMaterial.new()
	sm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	s.material = sm
	s.z_index = 6
	s.z_as_relative = false
	add_child(s)

## A shallow puddle: dark, flat, and shiny, so lamps glint in it.
func _puddle(r: Rect2) -> void:
	var w := int(r.size.x)
	var h := int(r.size.y)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var spec := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = _rng.randi()
	n.frequency = 0.02
	for y in h:
		for x in w:
			var d := Vector2((x - w / 2.0) / (w / 2.0), (y - h / 2.0) / (h / 2.0)).length()
			var edge := 0.75 + n.get_noise_2d(x, y) * 0.35
			var a := clampf((edge - d) * 6.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(0.05, 0.06, 0.1, a * 0.75))
			spec.set_pixel(x, y, Color(1, 1, 1, a))
	var ct := CanvasTexture.new()
	ct.diffuse_texture = ImageTexture.create_from_image(img)
	ct.specular_texture = ImageTexture.create_from_image(spec)
	ct.specular_color = Color(1, 1, 1)
	ct.specular_shininess = 0.85
	var sp := Sprite2D.new()
	sp.texture = ct
	sp.position = r.get_center()
	add_child(sp)

func _process(delta: float) -> void:
	if _term_halo != null:
		# The screen glow turns from hack-me cyan to done green.
		_term_halo.modulate = Color(Color("3fc6d6") if not room.cleared else Color("4ad07a"), 0.45)
	if _flicker == null:
		return
	_flicker_t -= delta
	if _flicker_t <= 0.0:
		# Mostly steady, with a burst of stutters every few seconds.
		var stutter := _rng.randf() < 0.35
		_flicker.energy = _flicker_base * (_rng.randf_range(0.15, 0.6) if stutter else 1.0)
		_flicker_t = _rng.randf_range(0.04, 0.12) if stutter else _rng.randf_range(0.6, 3.5)

func _draw() -> void:
	var atmos: Dictionary = room.data.get("atmos", {})
	_draw_wall_ao()
	_draw_cracks()
	for cb in atmos.get("cables", []):
		_cable(cb[0], cb[1], cb[2] if cb.size() > 2 else 30.0)
	# Grime and oil: soft dark blotches, seeded per room so they never move.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room.id + "grime")
	for i in int(atmos.get("grime", 26)):
		var p := Vector2(rng.randf_range(100, 1820), rng.randf_range(260, 1000))
		var rad := rng.randf_range(20, 90)
		for k in 5:
			var off := Vector2(rng.randf_range(-rad, rad), rng.randf_range(-rad, rad) * 0.57)
			_ellipse(p + off, rad * rng.randf_range(0.4, 0.9), Color(0.02, 0.02, 0.03, rng.randf_range(0.05, 0.12)))
	# Painted floor markings (squashed for the 3/4 view).
	for m in atmos.get("markings", []):
		match m.kind:
			"stripes":
				var r: Rect2 = m.rect
				var x := r.position.x
				while x < r.end.x:
					draw_colored_polygon(PackedVector2Array([
						Vector2(x, r.end.y), Vector2(x + 20, r.end.y),
						Vector2(x + 40, r.position.y), Vector2(x + 20, r.position.y)]),
						Color("f2b866", 0.28))
					x += 48.0
			"text":
				# Worn stencil paint: letters at uneven strength, scuffed through
				# with floor-coloured wear marks.
				var font := ThemeDB.fallback_font
				var fs := int(m.get("size", 150))
				var col: Color = m.get("color", Color("a9a8b8"))
				var wear := RandomNumberGenerator.new()
				wear.seed = hash(m.text)
				draw_set_transform(m.pos, 0.0, Vector2(1.0, 0.57))
				var x := 0.0
				for ch in String(m.text):
					draw_string(font, Vector2(x, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, wear.randf_range(0.10, 0.22)))
					x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				for i in int(x / 9.0):
					var c := Vector2(wear.randf_range(0, x), wear.randf_range(-fs * 0.8, 0))
					draw_circle(c, wear.randf_range(3, 14), Color(0.10, 0.09, 0.09, wear.randf_range(0.25, 0.55)))
				draw_set_transform(Vector2.ZERO)
			"line":
				draw_line(m["from"], m["to"], Color(m.get("color", Color("f2b866")), 0.3), 10.0)
	for p in atmos.get("steam", []):
		draw_rect(Rect2(p - Vector2(40, 14), Vector2(80, 28)), Color(0.05, 0.05, 0.07, 0.9))
		for i in 5:
			draw_line(p + Vector2(-34 + i * 17, -10), p + Vector2(-34 + i * 17, 10), Color(0.3, 0.3, 0.36, 0.9), 3.0)

## Dark falloff where the floor meets the walls (ambient occlusion), so the
## walls sit on the floor instead of floating over it.
func _draw_wall_ao() -> void:
	var W := SliceRoom.SIZE.x
	var H := SliceRoom.SIZE.y
	var top := SliceRoom.WALL_TOP
	var wl := SliceRoom.WALL
	var dark := Color(0, 0, 0, 0.6)
	var clear := Color(0, 0, 0, 0)
	_grad(Rect2(wl, top, W - 2 * wl, 90), dark, dark, clear, clear)
	_grad(Rect2(wl, top, 70, H - top - wl), dark, clear, clear, dark)
	_grad(Rect2(W - wl - 70, top, 70, H - top - wl), clear, dark, dark, clear)
	_grad(Rect2(wl, H - wl - 50, W - 2 * wl, 50), clear, clear, Color(0, 0, 0, 0.4), Color(0, 0, 0, 0.4))

## Quad with a colour per corner: top-left, top-right, bottom-right, bottom-left.
func _grad(r: Rect2, tl: Color, tr: Color, br: Color, bl: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([tl, tr, br, bl]))

## Hairline cracks in the concrete, seeded per room.
func _draw_cracks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room.id + "cracks")
	for i in 9:
		var p := Vector2(rng.randf_range(140, 1780), rng.randf_range(300, 980))
		var dir := Vector2.from_angle(rng.randf_range(0, TAU))
		var pts := PackedVector2Array([p])
		for k in rng.randi_range(4, 8):
			dir = dir.rotated(rng.randf_range(-0.7, 0.7))
			p += Vector2(dir.x, dir.y * 0.57) * rng.randf_range(14, 38)
			pts.append(p)
		draw_polyline(pts, Color(0.02, 0.02, 0.03, 0.55), 2.0)
		if pts.size() > 3:
			var b := pts[2]
			var bd := Vector2.from_angle(rng.randf_range(0, TAU))
			draw_line(b, b + Vector2(bd.x, bd.y * 0.57) * rng.randf_range(20, 50), Color(0.02, 0.02, 0.03, 0.45), 1.5)

## A floor cable lying in a loose curve, with a faint highlight on top.
func _cable(a: Vector2, b: Vector2, bow: float) -> void:
	var pts := PackedVector2Array()
	var n := (b - a).orthogonal().normalized()
	for i in 25:
		var t := i / 24.0
		pts.append(a.lerp(b, t) + n * sin(t * PI) * bow + n * sin(t * TAU * 2.0) * bow * 0.15)
	draw_polyline(pts, Color(0.0, 0.0, 0.0, 0.5), 9.0)
	draw_polyline(pts, Color(0.06, 0.06, 0.08, 1.0), 5.0)
	var hi := PackedVector2Array()
	for p in pts:
		hi.append(p + Vector2(0, -1.5))
	draw_polyline(hi, Color(0.35, 0.36, 0.42, 0.35), 1.5)

## A faint lit lip along the room-side edge of the side and front walls,
## so their tops read as thick walls even outside the lamps' reach.
func _wall_rims() -> void:
	var W := SliceRoom.SIZE
	var wl := SliceRoom.WALL
	var sides := {}
	for d in room.data.get("doors", []):
		sides[d.side] = true
	var runs := {
		"west": [Vector2(wl - 2, SliceRoom.WALL_TOP - 40), Vector2(wl - 2, W.y - wl + 40)],
		"east": [Vector2(W.x - wl + 2, SliceRoom.WALL_TOP - 40), Vector2(W.x - wl + 2, W.y - wl + 40)],
		"south": [Vector2(wl, W.y - wl + 40), Vector2(W.x - wl, W.y - wl + 40)],
	}
	for side in runs:
		var a: Vector2 = runs[side][0]
		var b: Vector2 = runs[side][1]
		var segs := [[a, b]]
		if sides.has(side):
			var g := SliceRoom.door_rect(side)
			if side == "south":
				segs = [[a, Vector2(g.position.x, a.y)], [Vector2(g.end.x, a.y), b]]
			else:
				segs = [[a, Vector2(a.x, g.position.y + 40)], [Vector2(a.x, g.end.y + 40), b]]
		for sg in segs:
			var ln := Line2D.new()
			ln.points = PackedVector2Array([sg[0], sg[1]])
			ln.width = 3.0
			ln.default_color = Color(0.62, 0.62, 0.70, 0.32)
			ln.material = _add_mat()
			add_child(ln)

## Soft contact shadow under a prop's footprint.
func _contact(r: Rect2) -> void:
	var sp := Sprite2D.new()
	sp.texture = _soft_dot(64)
	sp.position = r.get_center() + Vector2(0, r.size.y * 0.1)
	sp.scale = Vector2(r.size.x * 1.5, r.size.y * 1.7 + 30) / 64.0
	sp.modulate = Color(0, 0, 0, 0.75)
	sp.z_index = -1
	add_child(sp)

func _ellipse(c: Vector2, r: float, col: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, 0.57))
	draw_circle(Vector2.ZERO, r, col)
	draw_set_transform(Vector2.ZERO)
