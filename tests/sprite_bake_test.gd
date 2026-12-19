extends Node

## Checks the sprite bake's output (R10, and the start of R12 conformance).
##
## Reads bake/sprite/bake_config.json and the sheet_meta.json the bake wrote;
## no expected value is restated here. Runs headless, no display needed:
##   ./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/sprite_bake_test.tscn
## Exits non-zero on failure.


var _failures: Array[String] = []
var _checks := 0
var cfg: Dictionary
var meta: Dictionary
var pal := {}

func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  ok   ", name)
	else:
		_failures.append(name)
		print("  FAIL ", name, "  ", detail)

func _ready() -> void:
	# Same `-- config=res://...` argument as the bake.
	var path := "res://bake/sprite/bake_config.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("config="):
			path = a.substr(7)
	print("sprite_bake_test: config ", path)
	cfg = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out_dir: String = cfg["out_dir"]
	var mtxt := FileAccess.get_file_as_string(out_dir + "sheet_meta.json")
	_check("sheet_meta.json exists", mtxt != "")
	if mtxt == "":
		_finish()
		return
	meta = JSON.parse_string(mtxt)
	for c in SpritePost.load_palette(cfg["palette"]):
		pal[c.to_html(false)] = true
	_check("palette has 16 colours", pal.size() == 16, str(pal.size()))

	var want := 0
	for a in cfg["animations"]:
		want += int(a["frames"])
	want = maxi(want, 1)   # a static prop bakes one "still" frame
	_check("frame count matches config", int(meta["frames"]) == want,
		"meta %d, config %d" % [meta["frames"], want])
	_check("meta model matches config", meta["model"] == cfg["model"])

	var cell: int = cfg["cell"]
	var scell: int = cell * int(cfg["smooth_scale"])
	var n: int = meta["frames"]
	var sheets := {}
	for k in ["pixel", "pixel_normal", "smooth", "smooth_normal"]:
		var img := Image.load_from_file(out_dir + meta["files"][k])
		sheets[k] = img
		var c := cell if k.begins_with("pixel") else scell
		_check("%s sheet is %dx%d" % [k, c * n, c],
			img != null and img.get_width() == c * n and img.get_height() == c,
			"" if img == null else "%dx%d" % [img.get_width(), img.get_height()])
	if sheets.values().has(null):
		_finish()
		return

	print("-- palette --")
	_palette_checks(sheets["pixel"], true)
	_palette_checks(sheets["smooth"], false)

	print("-- pivot and size --")
	var ground: int = cfg["ground_row"]
	var fig: int = cfg["figure_px"]
	var boxes := []
	var bad_ground := []
	var bad_height := []
	var bad_centre := []
	for i in n:
		var r := _bbox(sheets["pixel"], Rect2i(i * cell, 0, cell, cell))
		boxes.append(r)
		if r.end.y - 1 != ground:
			bad_ground.append("%d:%d" % [i, r.end.y - 1])
		if r.size.y < fig - 3 or r.size.y > fig:
			bad_height.append("%d:%d" % [i, r.size.y])
		var cx := _centroid_x(sheets["pixel"], Rect2i(i * cell, 0, cell, cell))
		if absf(cx - cell / 2.0) > 4.0:
			bad_centre.append("%d:%.1f" % [i, cx])
	_check("feet on ground_row in every frame", bad_ground.is_empty(), str(bad_ground))
	_check("figure height %d-%d px in every frame" % [fig - 3, fig], bad_height.is_empty(), str(bad_height))
	_check("figure centred on pivot (+-4 px)", bad_centre.is_empty(), str(bad_centre))
	_check("figure fits inside its cell (no clipping)", _no_edge_touch(sheets["pixel"], cell, n))

	var sb := _bbox(sheets["smooth"], Rect2i(0, 0, scell, scell))
	var s: int = cfg["smooth_scale"]
	_check("smooth sheet registered with pixel sheet",
		absi(sb.end.y - boxes[0].end.y * s) <= s,
		"smooth bottom %d vs pixel %d x%d" % [sb.end.y, boxes[0].end.y, s])

	print("-- animation --")
	for a in meta["animations"]:
		var frames := []
		for j in int(a["count"]):
			frames.append(sheets["pixel"].get_region(Rect2i((a["first"] + j) * cell, 0, cell, cell)))
		var dup := 0
		for j in frames.size():
			if frames[j].get_data() == frames[(j + 1) % frames.size()].get_data():
				dup += 1
		if a["id"] == "walk":
			_check("walk: every frame differs from the next", dup == 0, "%d repeats" % dup)
			var spread := 0
			for j in frames.size():
				var r: Rect2i = boxes[a["first"] + j]
				spread = maxi(spread, r.size.x)
			_check("walk: legs open to a stride (bbox >= 20 px wide)", spread >= 20, str(spread))
		else:
			var w0: int = boxes[a["first"]].size.x
			var jitter := 0
			for j in frames.size():
				jitter = maxi(jitter, absi(boxes[a["first"] + j].size.x - w0))
			_check("%s: silhouette stable (width jitter <= 1 px)" % a["id"], jitter <= 1, str(jitter))

	print("-- normal maps --")
	_normal_checks(sheets["pixel"], sheets["pixel_normal"], "pixel")
	_normal_checks(sheets["smooth"], sheets["smooth_normal"], "smooth")
	_finish()

func _palette_checks(img: Image, hard: bool) -> void:
	var off := 0
	var soft := 0
	var used := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if c.a < 1.0:
				soft += 1
			var h := c.to_html(false)
			used[h] = true
			if not pal.has(h):
				off += 1
	var tag := "pixel" if hard else "smooth"
	_check("%s: every visible pixel is a palette colour" % tag, off == 0, "%d off-palette" % off)
	if hard:
		_check("pixel: alpha is 0 or 1 only", soft == 0, "%d soft pixels" % soft)
	_check("%s: uses at least 5 palette colours" % tag, used.size() >= 5, str(used.size()))

func _normal_checks(alb: Image, nrm: Image, tag: String) -> void:
	var mismatch := 0
	var away := 0
	var opaque := 0
	for y in alb.get_height():
		for x in alb.get_width():
			var a := alb.get_pixel(x, y).a
			var c := nrm.get_pixel(x, y)
			if (a > 0.0) != (c.a > 0.0):
				mismatch += 1
			if a > 0.0:
				opaque += 1
				# z packs toward-camera; visible surfaces can't face away.
				if c.b < 0.45:
					away += 1
	_check("%s normals share the albedo mask" % tag, mismatch == 0, "%d px differ" % mismatch)
	_check("%s normals face the camera" % tag, away <= opaque / 100, "%d of %d" % [away, opaque])

func _bbox(img: Image, r: Rect2i) -> Rect2i:
	return img.get_region(r).get_used_rect()

func _centroid_x(img: Image, r: Rect2i) -> float:
	var sx := 0.0
	var n := 0
	for y in r.size.y:
		for x in r.size.x:
			if img.get_pixel(r.position.x + x, y).a > 0.0:
				sx += x + 0.5
				n += 1
	return sx / max(n, 1)

func _no_edge_touch(img: Image, cell: int, n: int) -> bool:
	for i in n:
		var r := _bbox(img, Rect2i(i * cell, 0, cell, cell))
		if r.position.x <= 0 or r.position.y <= 0 or r.end.x >= cell:
			return false
	return true

func _finish() -> void:
	print("\n%d checks, %d failed" % [_checks, _failures.size()])
	get_tree().quit(1 if _failures.size() > 0 else 0)
