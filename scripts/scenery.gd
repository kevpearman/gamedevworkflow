class_name Scenery
extends Node2D

## Dresses a room with the baked environment kit (R11 first test), in layers:
##   skyline  parallax image, seen only through the window glass
##   back     wall, wainscot, window, floor, ceiling and side walls (tiles)
##   mid      ceiling duct run (tiles)
##   front    foreground pillar (tiles, in front of the player)
##   light    CanvasModulate darkness + 2D lights that read the normal map
##
## The room's blocks stay: they are the collision and the layout. The window
## and pillar are placed where the room file's Window and Pillar blocks are,
## so moving those blocks moves the art. Props stay as blocks for now.
##
## Tab cycles blocks -> smooth -> pixel while playing, for the style test.

const TILE := 32
const STYLES := ["blocks", "smooth", "pixel"]

@export_enum("blocks", "smooth", "pixel") var style := "smooth":
	set(v):
		style = v
		if is_inside_tree():
			_rebuild()

## Floor top in room pixels; tile rows are aligned to it.
@export var floor_y := 300.0

## Backdrop / Structure / Foreground blocks whose art the kit replaces.
const REPLACED := ["Backdrop/BackWall", "Backdrop/Wainscot", "Backdrop/WainscotRail",
	"Backdrop/Panel0", "Backdrop/PanelIn0", "Backdrop/Panel1", "Backdrop/PanelIn1",
	"Backdrop/Panel2", "Backdrop/PanelIn2", "Backdrop/Window", "Backdrop/Mullion",
	"Backdrop/Pool", "Backdrop/Glow", "Backdrop/CeilingBand",
	"Structure/Floor", "Structure/WallL", "Structure/WallR", "Structure/Ceiling",
	"Foreground/Pillar", "Foreground/PillarEdge"]

var _meta: Dictionary = {}
var _built: Array[Node] = []

func _ready() -> void:
	_meta = load_meta()
	_rebuild.call_deferred()

static func load_meta() -> Dictionary:
	var f := FileAccess.open("res://art/kit/kit_meta.json", FileAccess.READ)
	if f == null:
		return {}
	return JSON.parse_string(f.get_as_text())

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_TAB:
		style = STYLES[(STYLES.find(style) + 1) % STYLES.size()]
		print("scenery: style ", style)

func _rebuild() -> void:
	for n in _built:
		n.queue_free()
	_built.clear()
	var room := get_parent()
	var on := style != "blocks" and not _meta.is_empty()
	for path in REPLACED:
		var b := room.get_node_or_null(path)
		if b and b.get_node_or_null(^"Art"):
			(b.get_node(^"Art") as CanvasItem).visible = not on
	if not on:
		return
	var bounds: Rect2 = room.bounds if "bounds" in room else Rect2(0, 0, 900, 400)
	var ts := _make_tileset()
	var oy := fposmod(floor_y, TILE)            # row origin so a row starts at floor_y
	var floor_row := int(round((floor_y - oy) / TILE))
	var cols := int(ceil(bounds.size.x / TILE))
	var last_col := cols - 1

	# Window position comes from the room file's Window block.
	var win_col := -100
	var win_row := -100
	var wb := room.get_node_or_null("Backdrop/Window") as Node2D
	if wb:
		win_col = int(round((wb.position.x - TILE * 1.5) / TILE))
		win_row = int(round((wb.position.y - TILE * 1.5 - oy) / TILE))
		_add_skyline(wb.position, bounds)

	var back := _layer("KitBack", ts, -50, Vector2(0, oy))
	for c in range(0, cols):
		for r in range(-1, floor_row + 4):
			var piece := ""
			var sub := Vector2i.ZERO
			if r <= 0:
				piece = "slab"                   # ceiling
			elif r == floor_row:
				piece = "floor"
			elif r > floor_row:
				piece = "slab"                   # floor body
			elif c == 0 or c == last_col:
				piece = "slab"                   # side walls
			elif c >= win_col and c < win_col + 3 and r >= win_row and r < win_row + 3:
				piece = "window"
				sub = Vector2i(c - win_col, r - win_row)
			elif r >= floor_row - 2:
				piece = "wainscot"
				sub = Vector2i(0, r - (floor_row - 2))
			else:
				piece = "wall"                   # 2x2 panels
				sub = Vector2i(posmod(c, 2), posmod(r - 1, 2))
			_put(back, Vector2i(c, r), piece, sub)

	var mid := _layer("KitMid", ts, -45, Vector2(0, oy))
	for c in range(1, last_col):
		_put(mid, Vector2i(c, 1), "duct", Vector2i((c - 1) % 2, 0))

	var pb := room.get_node_or_null("Foreground/Pillar") as Node2D
	if pb:
		var front := _layer("KitFront", ts, 10, Vector2(pb.position.x - TILE * 0.5, oy))
		front.self_modulate = Color(0.45, 0.45, 0.55)   # foreground sits in shadow
		for r in range(0, floor_row):
			var sub := 1
			if r == 0:
				sub = 0
			elif r == floor_row - 1:
				sub = 2
			_put(front, Vector2i(0, r), "pillar", Vector2i(0, sub))

	_add_lights(room, wb)

func _make_tileset() -> TileSet:
	var ct := CanvasTexture.new()
	ct.diffuse_texture = load("res://art/kit/kit_%s.png" % style)
	ct.normal_texture = load("res://art/kit/kit_normal.png")
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var src := TileSetAtlasSource.new()
	src.texture = ct
	src.texture_region_size = Vector2i(TILE, TILE)
	var grid: Array = _meta["atlas_tiles"]
	for y in int(grid[1]):
		for x in int(grid[0]):
			src.create_tile(Vector2i(x, y))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	return ts

func _layer(lname: String, ts: TileSet, z: int, pos: Vector2) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = lname
	l.tile_set = ts
	l.z_index = z
	l.position = pos
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(l)
	_built.append(l)
	return l

func _put(l: TileMapLayer, cell: Vector2i, piece: String, sub: Vector2i) -> void:
	var p: Dictionary = _meta["pieces"][piece]
	l.set_cell(cell, 0, Vector2i(int(p["x"]) + sub.x, int(p["y"]) + sub.y))

func _add_skyline(window_pos: Vector2, bounds: Rect2) -> void:
	var tex: Texture2D = load("res://art/kit/skyline_%s.png" % style)
	var px := Parallax2D.new()
	px.name = "Skyline"
	px.scroll_scale = Vector2(0.25, 1.0)
	px.repeat_size = Vector2(tex.get_width(), 0)
	px.repeat_times = 3
	px.z_index = -60
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Horizon sits near the bottom of the window glass.
	spr.position = Vector2(bounds.position.x, window_pos.y + 50 - tex.get_height())
	px.add_child(spr)
	add_child(px)
	_built.append(px)

func _radial(c: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_color(1, Color(c, 0.0))
	g.add_point(0.45, Color(c, 0.35))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t

func _light(pos: Vector2, c: Color, energy: float, scale: float, height: float) -> void:
	var l := PointLight2D.new()
	l.texture = _radial(Color.WHITE)
	l.color = c
	l.energy = energy
	l.texture_scale = scale
	l.height = height
	l.position = pos
	add_child(l)
	_built.append(l)

## Practical lights only (ART-DIRECTION): the wall sconce and desk lamp are
## amber, the window is cyan from the city outside.
func _add_lights(room: Node, window_block: Node2D) -> void:
	var cm := CanvasModulate.new()
	cm.color = Color(0.36, 0.37, 0.46)
	add_child(cm)
	_built.append(cm)
	var amber := Color("F2B866")
	var cyan := Color("3FC6D6")
	var sconce := room.get_node_or_null("Backdrop/Sconce") as Node2D
	if sconce:
		_light(sconce.position + Vector2(0, -10), amber, 1.3, 1.6, 30.0)
	var lamp := room.get_node_or_null("Props/DeskLamp") as Node2D
	if lamp:
		_light(lamp.position + Vector2(0, 4), amber, 0.9, 0.9, 20.0)
	if window_block:
		_light(window_block.position + Vector2(0, 10), cyan, 1.1, 2.0, 40.0)
