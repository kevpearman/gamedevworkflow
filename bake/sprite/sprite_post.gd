class_name SpritePost
extends RefCounted

## Turns a supersampled render into game sprites, in two styles:
##
##   pixel  -- one sprite pixel per SxS block. A block is opaque only if enough
##             of it is covered; its colour is the most common palette colour
##             among its covered samples (a vote, not an average, so parts keep
##             crisp edges instead of blending into mud). Alpha is 0 or 255.
##   smooth -- box-filtered down to a higher resolution with premultiplied
##             alpha, then every colour snapped to the palette. Edges keep soft
##             alpha; the palette snap gives the cel-shaded banding.
##
## Palette distance is measured in OKLab so the snap follows perceived colour.

var palette: PackedColorArray = PackedColorArray()
var _lab: Array[Vector3] = []
var _cache := {}

static func load_palette(path: String) -> PackedColorArray:
	var out := PackedColorArray()
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "palette missing: " + path)
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		out.append(Color(line))
	return out

func _init(palette_path: String) -> void:
	palette = load_palette(palette_path)
	for c in palette:
		_lab.append(oklab(c))

static func oklab(c: Color) -> Vector3:
	var r := _lin(c.r)
	var g := _lin(c.g)
	var b := _lin(c.b)
	var l := pow(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b, 1.0 / 3.0)
	var m := pow(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b, 1.0 / 3.0)
	var s := pow(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b, 1.0 / 3.0)
	return Vector3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)

static func _lin(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)

## Index of the nearest palette colour. Cached on 6 bits per channel.
func nearest(c: Color) -> int:
	var key := (int(c.r * 63.0) << 12) | (int(c.g * 63.0) << 6) | int(c.b * 63.0)
	if _cache.has(key):
		return _cache[key]
	var lab := oklab(c)
	var best := 0
	var bd := INF
	for i in _lab.size():
		var d := lab.distance_squared_to(_lab[i])
		if d < bd:
			bd = d
			best = i
	_cache[key] = best
	return best

func to_pixel(hi: Image, s: int, coverage: float) -> Image:
	var w := hi.get_width() / s
	var h := hi.get_height() / s
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var need := int(ceil(coverage * s * s))
	for by in h:
		for bx in w:
			var votes := {}
			var n := 0
			for y in s:
				for x in s:
					var c := hi.get_pixel(bx * s + x, by * s + y)
					if c.a < 0.5:
						continue
					n += 1
					var k := nearest(c)
					votes[k] = votes.get(k, 0) + 1
			if n < need:
				out.set_pixel(bx, by, Color(0, 0, 0, 0))
				continue
			var best := -1
			var bv := -1
			for k in votes:
				if votes[k] > bv:
					bv = votes[k]
					best = k
			out.set_pixel(bx, by, palette[best])
	return out

## grade: 1.0 = snap fully to the palette; 0.0 = keep the render's colours;
## in between = pull each colour that far toward its nearest palette colour
## (a colour grade rather than a hard snap, for textured models).
func to_smooth(hi: Image, f: int, grade: float = 1.0) -> Image:
	var w := hi.get_width() / f
	var h := hi.get_height() / f
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var inv := 1.0 / float(f * f)
	for by in h:
		for bx in w:
			var acc := Vector3.ZERO
			var a := 0.0
			for y in f:
				for x in f:
					var c := hi.get_pixel(bx * f + x, by * f + y)
					acc += Vector3(c.r, c.g, c.b) * c.a
					a += c.a
			if a <= 0.0:
				out.set_pixel(bx, by, Color(0, 0, 0, 0))
				continue
			var rgb := acc / a
			var alpha := a * inv
			# Very faint edge samples become noise once snapped; drop them.
			if alpha < 0.12:
				out.set_pixel(bx, by, Color(0, 0, 0, 0))
				continue
			var src := Color(rgb.x, rgb.y, rgb.z)
			var p := src
			if grade >= 1.0:
				p = palette[nearest(src)]   # exact: a lerp by 1.0 can round off-palette
			elif grade > 0.0:
				p = src.lerp(palette[nearest(src)], grade)
			out.set_pixel(bx, by, Color(p.r, p.g, p.b, alpha))
	return out

## Downsample a normal render using the albedo sprite's alpha as the mask.
## Normals are averaged as vectors and renormalised.
static func normals_down(hi_n: Image, mask: Image) -> Image:
	var w := mask.get_width()
	var h := mask.get_height()
	var f := hi_n.get_width() / w
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for by in h:
		for bx in w:
			var a := mask.get_pixel(bx, by).a
			if a <= 0.0:
				out.set_pixel(bx, by, Color(0.5, 0.5, 1.0, 0.0))
				continue
			var acc := Vector3.ZERO
			for y in f:
				for x in f:
					var c := hi_n.get_pixel(bx * f + x, by * f + y)
					if c.a < 0.5:
						continue
					acc += Vector3(c.r, c.g, c.b) * 2.0 - Vector3.ONE
			var n := acc.normalized() if acc.length() > 0.001 else Vector3(0, 0, 1)
			n = n * 0.5 + Vector3(0.5, 0.5, 0.5)
			out.set_pixel(bx, by, Color(n.x, n.y, n.z, a))
	return out
