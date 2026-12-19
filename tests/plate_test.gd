extends Node

## Asset-pipeline checks.
##
## Three layers, in increasing cost:
##
##   IMPORT   -- the binary assets landed, imported, and are readable back.
##               This is the part the plaintext thesis was avoiding.
##   PLATE    -- the baked plates are registered against the room's own
##               geometry. Every expected value is computed from the room file
##               or bake_meta.json, never restated here: stale duplicated
##               constants are the project's recurring bug class.
##   OCCLUDE  -- the character is actually hidden by the depth plate, measured
##               by counting its pixels in a rendered frame.
##
## Exits non-zero on failure.

const ROOM_ID := "west_corridor"

var _failures: Array[String] = []
var _checks := 0
var _meta: Dictionary = {}
var _main: Node
var _room: Node
var _player: Walker
var _n := 0
var _pillars: Array = []
var _pix: Dictionary = {}

func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  ok   ", name)
	else:
		_failures.append(name)
		print("  FAIL ", name, "  ", detail)

func _ready() -> void:
	_import_checks()
	_plate_checks()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_player = _main.get_node("Player")

# --- import -----------------------------------------------------------------

func _import_checks() -> void:
	print("-- imported binaries --")

	var font := load("res://assets/PT_Sans-Narrow-Regular.ttf") as FontFile
	_check("font resource loads", font != null)
	if font != null:
		var w := font.get_string_size("West Corridor", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 14).x
		_check("font measures a real string", w > 20.0, "width=%.1f" % w)

	for a in ["step_stone", "room_tone"]:
		var s := load("res://assets/%s.wav" % a) as AudioStream
		_check("audio %s loads" % a, s != null)
		if s != null:
			_check("audio %s has duration" % a, s.get_length() > 0.05,
				"len=%.3f" % s.get_length())

	# The reviewability question from R1: what actually enters version control.
	# Every binary must carry a .import sidecar, and that sidecar must be text.
	for rel in ["assets/PT_Sans-Narrow-Regular.ttf", "assets/step_stone.wav",
			"assets/room_tone.wav", "art/corridor_colour.png",
			"art/corridor_depth.png"]:
		var imp := "res://%s.import" % rel
		var ok := FileAccess.file_exists(imp)
		_check("%s has a .import sidecar" % rel, ok)
		if ok:
			var f := FileAccess.open(imp, FileAccess.READ)
			var head := f.get_as_text().substr(0, 40)
			f.close()
			_check("%s sidecar is plain text" % rel, head.begins_with("["),
				head.substr(0, 20))

# --- plate registration -----------------------------------------------------

func _plate_checks() -> void:
	print("-- plate registration --")
	_meta = Plate.load_meta()
	_check("bake_meta.json parses", not _meta.is_empty())
	if _meta.is_empty():
		return

	var colour := load("res://art/corridor_colour.png") as Texture2D
	var depth := load("res://art/corridor_depth.png") as Texture2D
	_check("both plates load", colour != null and depth != null)
	if colour == null or depth == null:
		return

	# The plate must match the room's declared footprint, not a number typed
	# into the bake script.
	var fp: Vector2 = RoomsData.ROOMS[ROOM_ID]["footprint"]
	_check("colour plate matches room footprint",
		colour.get_size() == fp, "%s vs %s" % [colour.get_size(), fp])
	_check("depth plate is registered to colour plate",
		depth.get_size() == colour.get_size(),
		"%s vs %s" % [depth.get_size(), colour.get_size()])

	var dimg := depth.get_image()
	dimg.decompress()

	# A depth plate that failed to encode still renders and still saves; it is
	# just flat. Distinct-value count is what catches that.
	var seen := {}
	for y in range(0, dimg.get_height(), 7):
		for x in range(0, dimg.get_width(), 7):
			seen[int(dimg.get_pixel(x, y).r * 255.0)] = true
	_check("depth plate is not degenerate", seen.size() > 32,
		"distinct=%d" % seen.size())

	# The projection the runtime uses must agree with the one the bake used.
	# Recomputed here from first principles rather than copied.
	var sin_t := float(_meta["sin_tilt"])
	var cos_t := float(_meta["cos_tilt"])
	var half := float(_meta["room_h"]) * 0.5
	var floor_y := float(_meta["floor_y"])
	var row := half + (floor_y - half) * cos_t + float(_meta["player_z"]) * sin_t
	_check("floor_row agrees with an independent recomputation",
		absf(row - float(_meta["floor_row"])) < 0.01,
		"%.4f vs %.4f" % [row, float(_meta["floor_row"])])

	# Plate origin must put the rendered floor line on the collision floor line.
	var origin := Plate.plate_origin(_meta)
	_check("plate origin lands the floor line on the collision floor",
		absf(float(_meta["floor_row"]) + origin.y - floor_y) < 0.01,
		"row %.2f + origin %.2f != %.2f" % [float(_meta["floor_row"]), origin.y, floor_y])

# --- pillar registration, against the room's own geometry -------------------

func _pillar_checks() -> void:
	print("-- pillars land where the room file says --")
	var depth := load("res://art/corridor_depth.png") as Texture2D
	var dimg := depth.get_image()
	dimg.decompress()

	var sin_t := float(_meta["sin_tilt"])
	var cos_t := float(_meta["cos_tilt"])
	var half := float(_meta["room_h"]) * 0.5
	var znear := float(_meta["z_near_enc"])
	var zfar := float(_meta["z_far_enc"])
	var cam_py := float(_meta["cam_py"])
	var cam_z := float(_meta["cam_z"])
	# Pillar z is a bake-side declaration; recover it from the plate instead of
	# restating it, by scanning the row where pillars are unambiguous.
	var scan_row := int(half + (250.0 - half) * cos_t)

	for p in _pillars:
		var px := int(p["x"])
		var d_at := dimg.get_pixel(px, scan_row).r
		# Depth of the player plane at the same row, from the same formula the
		# shader uses. A pillar must read nearer than that.
		var room_y := (float(scan_row) - half) / cos_t + half
		var d_plane := ((room_y + cam_py) * sin_t + cam_z * cos_t - znear) / (zfar - znear)
		_check("pillar at x=%d reads nearer than the character plane" % px,
			d_at < d_plane - 0.01, "plate=%.3f plane=%.3f" % [d_at, d_plane])

	# And the gaps between pillars must not.
	if _pillars.size() >= 2:
		var midx := int((float(_pillars[0]["x"]) + float(_pillars[1]["x"])) * 0.5)
		var d_gap := dimg.get_pixel(midx, scan_row).r
		var room_y2 := (float(scan_row) - half) / cos_t + half
		var d_plane2 := ((room_y2 + cam_py) * sin_t + cam_z * cos_t - znear) / (zfar - znear)
		_check("open floor between pillars reads further than the plane",
			d_gap > d_plane2, "plate=%.3f plane=%.3f" % [d_gap, d_plane2])

# --- runtime ----------------------------------------------------------------

var _ref: Image

## Counting pixels that "look like the character" does not work: the plate is
## full of blue-grey window light, and the count comes back larger than the
## character. Instead, render the same frame twice -- once with the character
## hidden -- and diff. That measures exactly the pixels the character put on
## screen, whatever colour they happen to be.
func _grab() -> Image:
	return get_viewport().get_texture().get_image()

func _count_player_pixels() -> int:
	if _ref == null:
		return -1
	var img := _grab()
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var a := img.get_pixel(x, y)
			var b := _ref.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.02:
				n += 1
	return n

## Horizontal offset from the feet pivot to the centre of the character's
## visible pixels in its current frame. 0 for anything that isn't a sprite.
func _visual_centre_offset() -> float:
	var spr := _player.get_node_or_null(^"Body/Sprite") as AnimatedSprite2D
	if spr == null:
		return 0.0
	var tex := spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	var used := tex.get_image().get_used_rect()
	var left := spr.offset.x + used.position.x
	# Offset and frame are in the sprite's own pixels; the sprite may be scaled.
	return (left + used.size.x * 0.5) * spr.scale.x

func _park(x: float) -> void:
	_player.global_position = Vector2(x, float(_meta["floor_y"]))
	_player.state = Walker.State.FREE
	_player.scale = Vector2.ONE
	var cam := _main.get_node("Camera") as Camera2D
	cam.position_smoothing_enabled = false
	cam.global_position = Vector2(x, float(_meta["floor_y"]) - 95.0)

func _finish() -> void:
	print("-- occlusion, measured in rendered pixels --")
	var behind: int = _pix.get("behind", -1)
	var open: int = _pix.get("open", -1)
	var edge: int = _pix.get("edge", -1)
	print("  pixels: behind=%d open=%d edge=%d" % [behind, open, edge])
	_check("character is visible on open floor", open > 40, "px=%d" % open)
	_check("character is hidden behind a pillar", behind == 0, "px=%d" % behind)
	_check("character is partly hidden on a pillar edge",
		edge > 0 and edge < open, "edge=%d open=%d" % [edge, open])

	print("\n%d checks, %d failed" % [_checks, _failures.size()])
	for f in _failures:
		print("  - ", f)
	get_tree().quit(1 if _failures.size() > 0 else 0)

func _process(_d: float) -> void:
	_n += 1
	match _n:
		6:
			_main.call("_load_room", ROOM_ID, "from_office")
		12:
			print("-- room with a plate --")
			_room = _main.get_node_or_null("WestCorridor")
			_check("room instanced", _room != null)
			if _room == null:
				_finish()
				return
			# Collision survives the plate: blocks are still there and still
			# solid; only their drawn polygons are off.
			var blocks := _room.find_children("*", "Block", true, false)
			var solid := 0
			var art_visible := 0
			for b in blocks:
				if b.collision_layer == 1:
					solid += 1
				var a := b.get_node_or_null(^"Art") as Polygon2D
				if a != null and a.visible:
					art_visible += 1
			_check("blocks still present", blocks.size() > 20,
				"n=%d" % blocks.size())
			_check("solid blocks still collide", solid > 0, "solid=%d" % solid)
			_check("block art is off, replaced by the plate", art_visible == 0,
				"still visible=%d" % art_visible)
			_check("plate sprite exists",
				_room.get_node_or_null("Plate") != null)

			for b in blocks:
				if str(b.name).begins_with("Pillar") and not str(b.name).contains("Edge"):
					_pillars.append({"x": b.position.x, "w": b.size.x})
			_pillars.sort_custom(func(a, c): return a["x"] < c["x"])
			_check("found pillars in the room file", _pillars.size() >= 3,
				"n=%d" % _pillars.size())

			var body := _player.get_node_or_null(^"Body") as Node2D
			_check("character wears the occlusion material",
				body != null and body.material is ShaderMaterial)

			_pillar_checks()
		16:
			# Centre the character's drawn pixels, not its feet pivot, on the
			# pillar: a sprite's silhouette is rarely symmetric about its feet.
			_park(float(_pillars[0]["x"]) - _visual_centre_offset())
			_player.visible = false
		24:
			_ref = _grab()
			_player.visible = true
		32:
			_pix["behind"] = _count_player_pixels()
			# Midway between the first two pillars: unambiguously in the open.
			_park((float(_pillars[0]["x"]) + float(_pillars[1]["x"])) * 0.5)
			_player.visible = false
		40:
			_ref = _grab()
			_player.visible = true
		48:
			_pix["open"] = _count_player_pixels()
			# Half on, half off: the pillar's right edge.
			_park(float(_pillars[2]["x"]) + float(_pillars[2]["w"]) * 0.5)
			_player.visible = false
		56:
			_ref = _grab()
			_player.visible = true
		64:
			_pix["edge"] = _count_player_pixels()
		68:
			_finish()
