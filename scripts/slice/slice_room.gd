class_name SliceRoom
extends Node2D

## One screen-sized room (1920x1080), Binding of Isaac style: the camera shows
## one room at a time and doors sit in the middle of the walls. Built from
## plain data so tests and the future floor generator read the same thing.
## Placeholder art is drawn in code.
##
## Rooms live side by side in one world: a room at cell (cx, cy) has its
## origin at cell * SIZE. Rects in the data are room-local.
##
## Pieces:
##   walls     solid, block movement and (later) bullets
##   low       railings / low cover: block walking, dash skims over them
##   pits      holes: walking in drops you, dash crosses them
##   doors     {side, to}: a gap in that wall leading to room `to`;
##             a shutter closes it while the room is locked
##   terminal  a hack point: interact to unlock the room's doors
##   kind      "entry" (safe) or "combat" (doors lock until cleared/hacked)
##   enemies   [{kind, pos}]: spawned when the room locks; killing them all
##             clears the room

signal unlocked
signal enemy_died(left: int)

const SIZE := Vector2(1920, 1080)
const WALL := 60.0
## The back (north) wall is drawn as a tall face, 3/4-view style, so the
## player's head never goes above the screen: feet stop ~WALL_TOP down.
const WALL_TOP := 230.0
const DOOR_W := 240.0      # gap in a north/south wall
const DOOR_H := 220.0      # gap in an east/west wall
## Middle of the walkable floor, where east/west doors are centred.
const FLOOR_MID_Y := (WALL_TOP + SIZE.y - WALL) / 2.0

var id: String
var data: Dictionary
var cell: Vector2i
var locked := false
var cleared := false
var _shutters := {}        # side -> StaticBody2D
## Baked art (bake/room/room_bake.tscn), if present: background, y-sorted
## props, shutter sprites. Without it the room draws placeholder shapes.
var art := false
var _shutter_sprites := {} # side -> Sprite2D
var _props: Array[Dictionary] = []   # {rect, sprite, home}: baked props that can be jolted
var terminal_sprite: Sprite2D      # baked Tripo terminal, if the room has one
var _lights: Array[PointLight2D] = []
var _alarm: Array[PointLight2D] = []
var _t := 0.0
var enemies: Array[SliceEnemy] = []
var spawned := false
## Held from the start: loading the guards' sheets when they spawn stalled the
## game just as the doors shut.
var _guard_textures: Array[Texture2D] = []

func _init(room_id: String = "", d: Dictionary = {}) -> void:
	id = room_id
	data = d
	cell = d.get("cell", Vector2i.ZERO)
	position = Vector2(cell) * SIZE
	cleared = d.get("kind", "entry") != "combat"

func origin() -> Vector2:
	return Vector2(cell) * SIZE

func rect() -> Rect2:
	return Rect2(origin(), SIZE)

func doors() -> Array:
	return data.get("doors", [])

func door_to(side: String) -> String:
	for d in doors():
		if d.side == side:
			return d.to
	return ""

## Gap rect (room-local) for a door on `side`.
static func door_rect(side: String) -> Rect2:
	match side:
		"north": return Rect2(SIZE.x / 2 - DOOR_W / 2, 0, DOOR_W, WALL_TOP)
		"south": return Rect2(SIZE.x / 2 - DOOR_W / 2, SIZE.y - WALL, DOOR_W, WALL)
		"west": return Rect2(0, FLOOR_MID_Y - DOOR_H / 2, WALL, DOOR_H)
		_: return Rect2(SIZE.x - WALL, FLOOR_MID_Y - DOOR_H / 2, WALL, DOOR_H)

## Where a player arriving through `side` should stand: inside the room, clear
## of the wall and its shutter.
static func arrival_point(side: String) -> Vector2:
	var r := door_rect(side)
	match side:
		"north": return Vector2(r.get_center().x, WALL_TOP + 70)
		"south": return Vector2(r.get_center().x, SIZE.y - WALL - 50)
		"west": return Vector2(WALL + 70, r.get_center().y)
		_: return Vector2(SIZE.x - WALL - 70, r.get_center().y)

func _ready() -> void:
	var sides := {}
	for d in doors():
		sides[d.side] = true
	for r: Rect2 in _border_pieces(sides):
		_body(r, 1)
	for r: Rect2 in data.get("walls", []):
		_body(r, 1).set_meta("surface", "metal")
	for r: Rect2 in data.get("low", []):
		_body(r, 8).set_meta("surface", "metal")
	for r: Rect2 in data.get("pits", []):
		add_child(Pit.new(Rect2(r.position + origin(), r.size)))
	for d in doors():
		var sh := _body(door_rect(d.side), 0)   # open until locked
		_shutters[d.side] = sh
	_build_art()
	_build_lights()
	if not data.get("enemies", []).is_empty():
		_guard_textures = SliceEnemy.sheet_textures(SliceEnemy.SHEET_DIR) + SliceEnemy.sheet_textures(SliceEnemy.FALL_DIR)
	if art:
		add_child(SliceAtmosphere.new(self))
	if data.has("terminal"):
		var t := Node2D.new()
		t.position = data.terminal
		t.add_to_group("terminal")
		t.set_meta("room", self)
		add_child(t)

## The four outer walls, split around any door gaps.
func _border_pieces(sides: Dictionary) -> Array:
	var out := []
	var walls := {
		"north": Rect2(0, 0, SIZE.x, WALL_TOP), "south": Rect2(0, SIZE.y - WALL, SIZE.x, WALL),
		"west": Rect2(0, 0, WALL, SIZE.y), "east": Rect2(SIZE.x - WALL, 0, WALL, SIZE.y),
	}
	for side in walls:
		var w: Rect2 = walls[side]
		if not sides.has(side):
			out.append(w)
			continue
		var g := door_rect(side)
		if side == "north" or side == "south":
			out.append(Rect2(w.position.x, w.position.y, g.position.x - w.position.x, w.size.y))
			out.append(Rect2(g.end.x, w.position.y, w.end.x - g.end.x, w.size.y))
		else:
			out.append(Rect2(w.position.x, w.position.y, w.size.x, g.position.y - w.position.y))
			out.append(Rect2(w.position.x, g.end.y, w.size.x, w.end.y - g.end.y))
	return out

# --- baked art and lights ------------------------------------------------------

static func _canvas_tex(dir: String, e: Dictionary) -> CanvasTexture:
	var ct := CanvasTexture.new()
	ct.diffuse_texture = load(dir + e.file)
	ct.normal_texture = load(dir + e.normal)
	return ct

func _sprite(dir: String, e: Dictionary, scale_f: float, sort_y: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _canvas_tex(dir, e)
	sp.centered = false
	sp.scale = Vector2.ONE / scale_f
	sp.position = Vector2(0, sort_y)
	# offset is in texture pixels, relative to the node's position
	sp.offset = Vector2(e.offset[0], e.offset[1]) - Vector2(0, sort_y) * scale_f
	add_child(sp)
	return sp

func _build_art() -> void:
	var dir := "res://art/rooms/%s/" % id
	if id == "" or not FileAccess.file_exists(dir + "room_meta.json"):
		return
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "room_meta.json"))
	var k: float = meta.render_scale
	art = true
	y_sort_enabled = true
	var bg := _sprite(dir, {"file": meta.bg.file, "normal": meta.bg.normal, "offset": [0, 0]}, k, 0.0)
	bg.z_index = -10
	for e in meta.props:
		var sp := _sprite(dir, e, k, e.sort_y)
		_props.append({"rect": Rect2(e.rect[0], e.rect[1], e.rect[2], e.rect[3]), "sprite": sp, "home": sp.position})
		if e.get("tag", "") == "terminal":
			terminal_sprite = sp
	for e in meta.shutters:
		var sp := _sprite(dir, e, k, 0.0)
		sp.z_index = -9
		_shutter_sprites[e.side] = sp
	_build_occluders()

## Knocks the prop standing on `body` about: it shifts `px` along `dir` and
## rocks back. Only the picture moves; what it blocks stays put.
func jolt_prop(body: StaticBody2D, dir: Vector2, px: float) -> void:
	if SliceFeel.v("marks") <= 0.0:
		return
	for p in _props:
		if not (p.rect as Rect2).has_point(body.position):
			continue
		var sp: Sprite2D = p.sprite
		if sp.has_meta("jolt"):
			(sp.get_meta("jolt") as Tween).kill()
		sp.position = p.home + dir * px
		var tw := create_tween()
		tw.tween_property(sp, ^"position", p.home, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		sp.set_meta("jolt", tw)
		return

## Shadow casters for the lamps: each full-height prop's floor footprint,
## inset a little so the prop's own lit face isn't swallowed by its shadow.
func _build_occluders() -> void:
	for r: Rect2 in data.get("walls", []):
		var o := LightOccluder2D.new()
		var poly := OccluderPolygon2D.new()
		var q := r.grow_individual(-10, -r.size.y * 0.45, -10, -6)
		poly.polygon = PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)])
		o.occluder = poly
		add_child(o)

func _build_lights() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.45))
	tex.gradient = g
	var lights: Array = data.get("lights", []).duplicate()
	# Each lit sign throws a little of its colour onto the wall and floor.
	for sg in data.get("signs", []):
		lights.append({"pos": sg.pos + Vector2(0, 60), "color": sg.color, "radius": 420, "energy": 0.8, "height": 60.0})
	for l in lights:
		var pl := PointLight2D.new()
		pl.texture = tex
		pl.position = l.pos
		pl.color = l.color
		pl.energy = l.get("energy", 1.0)
		pl.texture_scale = float(l.get("radius", 400)) / 128.0
		pl.height = l.get("height", 160.0)
		if l.get("fixture", "") == "wall_lamp":
			# Lamps cast soft shadows off the crates (occluders below).
			pl.shadow_enabled = true
			pl.shadow_filter = Light2D.SHADOW_FILTER_PCF13
			pl.shadow_filter_smooth = 6.0
			pl.shadow_color = Color(0, 0, 0, 0.55)
		add_child(pl)
		_lights.append(pl)
		if l.get("when", "") == "locked":
			pl.set_meta("base", pl.energy)
			pl.visible = false
			_alarm.append(pl)

func _process(delta: float) -> void:
	_t += delta
	for pl in _alarm:
		pl.visible = locked
		pl.energy = float(pl.get_meta("base")) * (0.55 + 0.45 * sin(_t * 6.0))

func _body(r: Rect2, layer: int) -> StaticBody2D:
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
	return b

## Close every door (entering an uncleared combat room).
func lock() -> void:
	if cleared:
		return
	locked = true
	spawn_enemies()
	_apply_shutters()

## Bring in the room's guards (once). Hacking the doors open doesn't send
## them away: they keep fighting until they're dead or you leave.
func spawn_enemies() -> void:
	if spawned:
		return
	spawned = true
	for e in data.get("enemies", []):
		var g := SliceEnemy.new()
		g.position = e.pos
		g.died.connect(_on_enemy_died)
		enemies.append(g)
		add_child(g)

func enemies_left() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive():
			n += 1
	return n

func _on_enemy_died(_e: SliceEnemy) -> void:
	var left := enemies_left()
	enemy_died.emit(left)
	if left == 0 and not cleared:
		unlock()

## Open the doors for good: room cleared or hacked.
func unlock() -> void:
	cleared = true
	locked = false
	_apply_shutters()
	unlocked.emit()

## Doors marked "sealed" (e.g. the exit, which needs a keycard) stay shut.
func is_sealed(side: String) -> bool:
	for d in doors():
		if d.side == side:
			return d.get("sealed", false)
	return false

func _apply_shutters() -> void:
	for side in _shutters:
		var shut := locked or is_sealed(side)
		_shutters[side].collision_layer = 1 if shut else 0
		if _shutter_sprites.has(side):
			_shutter_sprites[side].visible = shut
	queue_redraw()

func door_shut(side: String) -> bool:
	return _shutters.has(side) and _shutters[side].collision_layer != 0

func _enter_tree() -> void:
	call_deferred("_apply_shutters")

func _draw() -> void:
	if art:
		if terminal_sprite == null:
			_draw_terminal()
		return
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("1c1e26"))
	for x in range(0, int(SIZE.x), 120):
		draw_line(Vector2(x, 0), Vector2(x, SIZE.y), Color("252833"), 2.0)
	for y in range(0, int(SIZE.y), 120):
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), Color("252833"), 2.0)
	for r: Rect2 in data.get("pits", []):
		draw_rect(r, Color("050508"))
		draw_rect(r, Color("3fd8e0", 0.5), false, 3.0)
	for r: Rect2 in data.get("low", []):
		draw_rect(r, Color("5a4a32"))
		if r.size.y > r.size.x:
			var y := r.position.y
			while y < r.end.y:
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, minf(y + 20, r.end.y)), Color("e8a33d"), 6.0)
				y += 40.0
		else:
			var x := r.position.x
			while x < r.end.x:
				draw_line(Vector2(x, r.position.y), Vector2(minf(x + 20, r.end.x), r.end.y), Color("e8a33d"), 6.0)
				x += 40.0
	for r: Rect2 in data.get("walls", []):
		draw_rect(r, Color("4b4f5c"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 18)), Color("6b7080"))
	var sides := {}
	for d in doors():
		sides[d.side] = true
	for r: Rect2 in _border_pieces(sides):
		draw_rect(r, Color("2e313c"))
	draw_rect(Rect2(0, WALL_TOP - 24, SIZE.x, 24), Color("3a3e4a"))   # skirting
	for d in doors():
		var g := door_rect(d.side)
		if door_shut(d.side):
			var c := Color("7a2a2a") if is_sealed(d.side) else Color("8a6a2a")
			draw_rect(g, c)
			var stripes := int(maxf(g.size.x, g.size.y) / 30.0)
			for i in stripes:
				if g.size.x > g.size.y:
					draw_line(Vector2(g.position.x + i * 30, g.position.y), Vector2(g.position.x + i * 30, g.end.y), Color(0, 0, 0, 0.35), 4.0)
				else:
					draw_line(Vector2(g.position.x, g.position.y + i * 30), Vector2(g.end.x, g.position.y + i * 30), Color(0, 0, 0, 0.35), 4.0)
		else:
			draw_rect(g, Color("14151b"))
			draw_rect(g, Color("3fd8e0", 0.35), false, 3.0)
	_draw_terminal()

func _draw_terminal() -> void:
	if data.has("terminal"):
		var p: Vector2 = data.terminal
		draw_rect(Rect2(p + Vector2(-34, -70), Vector2(68, 70)), Color("4b4f5c"))
		draw_rect(Rect2(p + Vector2(-26, -62), Vector2(52, 30)), Color("3fd8e0") if not cleared else Color("2a5a40"))
