extends Node

## Scenery kit checks (R11 first test). Runs headless:
##   ./Godot... --headless res://tests/scenery_test.tscn
## Exits non-zero on failure.

const PALETTE := ["0b0c14", "161826", "23243a", "2f3044", "474a61", "6e7088", "a9a8b8",
	"3a2a22", "6b573d", "a87a4a", "f2b866", "ffe9c2", "1e5a6b", "3fc6d6", "d8fbff", "e0384a"]

var _checks := 0
var _fails: Array[String] = []

func _check(ok: bool, what: String) -> void:
	_checks += 1
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_fails.append(what)

func _img(path: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(path))

func _piece_rect(meta: Dictionary, name: String) -> Rect2i:
	var p: Dictionary = meta["pieces"][name]
	var t: int = meta["tile"]
	return Rect2i(int(p["x"]) * t, int(p["y"]) * t, int(p["w"]) * t, int(p["h"]) * t)

## Mean colour difference between two pixel columns (or rows) of an image.
func _edge_diff(img: Image, a: Vector2i, b: Vector2i, step: Vector2i, n: int) -> float:
	var total := 0.0
	for i in n:
		var ca := img.get_pixelv(a + step * i)
		var cb := img.get_pixelv(b + step * i)
		total += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
	return total / n

func _ready() -> void:
	print("-- scenery kit --")
	var meta := Scenery.load_meta()
	_check(not meta.is_empty(), "kit_meta.json loads")
	for name in ["wall", "wainscot", "slab", "floor", "window", "pillar", "duct"]:
		_check(meta["pieces"].has(name), "atlas has piece '%s'" % name)

	var smooth := _img("res://art/kit/kit_smooth.png")
	var pixel := _img("res://art/kit/kit_pixel.png")
	var normal := _img("res://art/kit/kit_normal.png")
	var grid: Array = meta["atlas_tiles"]
	var want := Vector2i(int(grid[0]), int(grid[1])) * int(meta["tile"])
	_check(smooth.get_size() == want and pixel.get_size() == want and normal.get_size() == want,
		"atlases are %s" % want)

	# Hard-pixel style: every opaque pixel is one of the 16 palette colours,
	# and alpha is hard (0 or 255).
	var off := 0
	var soft := 0
	for y in pixel.get_height():
		for x in pixel.get_width():
			var c := pixel.get_pixel(x, y)
			if c.a8 != 0 and c.a8 != 255:
				soft += 1
			if c.a8 == 255 and not PALETTE.has(c.to_html(false)):
				off += 1
	_check(off == 0, "pixel atlas is on-palette (%d off)" % off)
	_check(soft == 0, "pixel atlas has hard alpha (%d soft)" % soft)

	# Tiling edges match by construction: a repeating piece's left column
	# should look like what follows its right column, i.e. itself.
	for name in ["wall", "wainscot", "duct", "slab"]:
		var r := _piece_rect(meta, name)
		var d := _edge_diff(smooth, r.position, r.position + Vector2i(r.size.x - 1, 0), Vector2i(0, 1), r.size.y)
		_check(d < 0.12, "%s left/right edges match (diff %.3f)" % [name, d])
	var wr := _piece_rect(meta, "wall")
	var dv := _edge_diff(smooth, wr.position, wr.position + Vector2i(0, wr.size.y - 1), Vector2i(1, 0), wr.size.x)
	_check(dv < 0.12, "wall top/bottom edges match (diff %.3f)" % dv)

	# Window glass is see-through for the skyline.
	var w := _piece_rect(meta, "window")
	_check(smooth.get_pixelv(w.position + Vector2i(24, 72)).a8 == 0, "window glass is transparent")

	# The normal map is not flat: bevels exist.
	var tilted := 0
	for y in range(0, normal.get_height(), 2):
		for x in range(0, normal.get_width(), 2):
			var n := normal.get_pixel(x, y)
			if n.a8 > 0 and n.b8 < 230:
				tilted += 1
	_check(tilted > 200, "normal map has bevels (%d tilted samples)" % tilted)

	var sky := _img("res://art/kit/skyline_smooth.png")
	var ds := _edge_diff(sky, Vector2i.ZERO, Vector2i(sky.get_width() - 1, 0), Vector2i(0, 1), sky.get_height())
	_check(ds < 0.08, "skyline tiles horizontally (diff %.3f)" % ds)

	_room_checks()

func _room_checks() -> void:
	print("-- west office dressing --")
	var room := (load("res://scenes/rooms/west_office.tscn") as PackedScene).instantiate()
	add_child(room)
	await get_tree().process_frame
	await get_tree().process_frame
	var sc := room.get_node("Scenery") as Scenery
	var back := sc.get_node_or_null("KitBack") as TileMapLayer
	_check(back != null and back.get_used_cells().size() > 300, "back layer built")
	_check(sc.get_node_or_null("KitFront") != null, "foreground pillar layer built")
	_check(sc.get_node_or_null("Skyline") != null, "skyline parallax built")
	var wall_art := room.get_node("Backdrop/BackWall/Art") as CanvasItem
	_check(not wall_art.visible, "block art hidden under the kit")
	var floor_body := room.get_node("Structure/Floor/Shape") as CollisionShape2D
	_check(not floor_body.disabled, "floor collision untouched")
	# Window tiles land where the room file's Window block is.
	var wb := room.get_node("Backdrop/Window") as Node2D
	var cell := back.local_to_map(back.to_local(wb.global_position))
	var wp: Dictionary = sc._meta["pieces"]["window"]
	var ac := back.get_cell_atlas_coords(cell)
	_check(ac.x >= int(wp["x"]) and ac.x < int(wp["x"]) + 3 and ac.y >= int(wp["y"]) and ac.y < int(wp["y"]) + 3,
		"window tiles sit on the Window block")
	sc.style = "blocks"
	await get_tree().process_frame
	_check(wall_art.visible, "blocks style restores block art")

	print("\n%d checks, %d failures" % [_checks, _fails.size()])
	get_tree().quit(1 if _fails.size() > 0 else 0)
