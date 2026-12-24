extends Node

## Kit props built in code instead of Tripo: shapes Tripo can't generate
## (thin beams, slats, mesh). Each one is exported as a GLB at
## art/props/<name>/source/<name>.glb with PBR textures, so the room bake
## places it exactly like a Tripo prop.
##
## Units: metres (Tripo models are metre-ish too; the room bake rescales by
## MODELS[name].h_m). Y up, front face towards +Z (the camera).
##
## Run:  ./Godot_v4.7.2-stable_linux.x86_64 --headless res://bake/kit/kit_build.tscn

const RACK_W := 2.7          # bay width, upright centre to centre (two pallets)
const RACK_D := 1.1          # frame depth
const RACK_H := 3.0          # upright height
const BEAM_LEVELS := [0.14, 1.55]   # beam top heights; loads sit on these
const POST := Vector2(0.11, 0.09)   # upright section (front face x side)
const BEAM := Vector2(0.06, 0.14)   # beam section (depth x height)
const BEVEL := 0.008

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1982
	_export(_rack(), "rack")
	_export(_pallet(), "pallet")
	print("kit_build: done")
	get_tree().quit()

# --- props -------------------------------------------------------------------

func _rack() -> Node3D:
	var root := Node3D.new()
	root.name = "rack"
	var upright := _metal_mat(Color("c8582a"), 11, true)     # safety orange
	var beam := _metal_mat(Color("2f5f8e"), 12, false)       # rack blue
	var steel := _metal_mat(Color("6c6f73"), 13, false)      # bare galvanised
	var st_up := _st()
	var st_beam := _st()
	var st_steel := _st()
	var hw := RACK_W / 2.0
	var hd := RACK_D / 2.0
	for sx in [-1.0, 1.0]:
		var x: float = sx * hw
		for sz in [-1.0, 1.0]:
			var z: float = sz * (hd - POST.y / 2.0)
			_cbox(st_up, Vector3(x, RACK_H / 2.0, z), Vector3(POST.x, RACK_H, POST.y), BEVEL, 0.0, true)
			_cbox(st_steel, Vector3(x, 0.006, z), Vector3(0.16, 0.012, 0.14))   # base plate
		# frame bracing: horizontals at foot and top, Z-diagonals between
		var brace := 0.035
		var inner := RACK_D - POST.y * 2.0
		for y in [0.18, RACK_H - 0.12]:
			_cbox(st_steel, Vector3(x, y, 0), Vector3(brace, brace, inner))
		var ys := [0.18, 0.9, 1.6, 2.3, RACK_H - 0.12]
		for i in ys.size() - 1:
			var za := -inner / 2.0 if i % 2 == 0 else inner / 2.0
			_strut(st_steel, Vector3(x, ys[i], za), Vector3(x, ys[i + 1], -za), brace)
	for y in BEAM_LEVELS + [RACK_H - 0.06]:
		for sz in [-1.0, 1.0]:
			var z: float = sz * (hd - POST.y - BEAM.x / 2.0 + 0.0)
			var by: float = y - BEAM.y / 2.0
			if y == RACK_H - 0.06:
				by = y - 0.04
			_cbox(st_beam, Vector3(0, by, z), Vector3(RACK_W - POST.x, BEAM.y if y != RACK_H - 0.06 else 0.08, BEAM.x))
			for sx in [-1.0, 1.0]:   # connector plates where beams hook on
				_cbox(st_steel, Vector3(sx * (hw - POST.x / 2.0 - 0.03), by, z + sz * 0.028), Vector3(0.06, 0.16, 0.006))
	# pallet support bars across each loaded level
	for y in BEAM_LEVELS:
		for t in [-0.62, 0.62]:
			_cbox(st_steel, Vector3(t, y - 0.01, 0), Vector3(0.04, 0.02, RACK_D - POST.y * 2.0))
	_add(root, st_up, upright, "uprights")
	_add(root, st_beam, beam, "beams")
	_add(root, st_steel, steel, "steel")
	# bay code plate on the front-left upright
	var plate := _st()
	_cbox(plate, Vector3(-hw + 0.0, 1.85, hd + 0.004), Vector3(0.085, 0.13, 0.006))
	_add(root, plate, _label_mat("A1\n07"), "bay_plate")
	return root

func _pallet() -> Node3D:
	var root := Node3D.new()
	root.name = "pallet"
	var wood := _wood_mat(21)
	var st := _st()
	var L := 1.2
	var W := 1.0
	# bottom boards (3, along X)
	for z in [-0.43, 0.0, 0.43]:
		_cbox(st, Vector3(_j(0.004), 0.011, z), Vector3(L, 0.022, 0.14 if z == 0.0 else 0.1), 0.004)
	# 9 blocks
	for x in [-0.53, 0.0, 0.53]:
		for z in [-0.43, 0.0, 0.43]:
			_cbox(st, Vector3(x, 0.022 + 0.039, z), Vector3(0.14 if x != 0.0 else 0.145, 0.078, 0.1 if z != 0.0 else 0.145), 0.004)
	# stringer boards (3, along X) on the blocks
	for z in [-0.43, 0.0, 0.43]:
		_cbox(st, Vector3(0, 0.1 + 0.011, z), Vector3(L, 0.022, 0.1 if z != 0.0 else 0.145), 0.004)
	# top deck boards (7, along Z)
	var xs := [-0.53, -0.355, -0.18, 0.0, 0.18, 0.355, 0.53]
	for i in xs.size():
		var w := 0.14 if i == 0 or i == 6 or i == 3 else 0.1
		var tilt := _j(0.01)
		var mi := Vector3(xs[i] + _j(0.006), 0.122 + 0.011, 0)
		_cbox(st, mi, Vector3(w, 0.022, W + _j(0.01)), 0.004, tilt)
	_add(root, st, wood, "wood")
	return root

# --- geometry ----------------------------------------------------------------

func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _add(root: Node3D, st: SurfaceTool, mat: Material, name: String) -> void:
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = st.commit()
	mi.mesh.surface_set_material(0, mat)
	root.add_child(mi)
	mi.owner = root

func _j(a: float) -> float:
	return _rng.randf_range(-a, a)

## Chamfered box: centre c, size s, bevel b, optional roll about Z.
## Built as the hull of 24 corner points; faces are flat-shaded, UVs are
## box-projected in metres so textures tile at a real-world scale.
func _cbox(st: SurfaceTool, c: Vector3, s: Vector3, b := BEVEL, roll := 0.0, local_uv := false) -> void:
	var h := s / 2.0
	b = minf(b, minf(h.x, minf(h.y, h.z)) * 0.5)
	var basis := Basis(Vector3(0, 0, 1), roll)
	var faces: Array = []
	# 6 main faces (inset quads)
	for axis in 3:
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sg
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			var a1 := (axis + 1) % 3
			var a2 := (axis + 2) % 3
			u[a1] = 1.0
			v[a2] = 1.0
			var ctr := n * h[axis]
			var eu := h[a1] - b
			var ev := h[a2] - b
			faces.append([ctr - u * eu - v * ev, ctr + u * eu - v * ev, ctr + u * eu + v * ev, ctr - u * eu + v * ev])
	# 12 edge bevels
	for axis in 3:
		var a1 := (axis + 1) % 3
		var a2 := (axis + 2) % 3
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var p := []
				for sa in [-1.0, 1.0]:
					var q1 := Vector3.ZERO
					q1[axis] = sa * (h[axis] - b)
					q1[a1] = s1 * h[a1]
					q1[a2] = s2 * (h[a2] - b)
					var q2 := Vector3.ZERO
					q2[axis] = sa * (h[axis] - b)
					q2[a1] = s1 * (h[a1] - b)
					q2[a2] = s2 * h[a2]
					p.append(q1)
					p.append(q2)
				faces.append([p[0], p[2], p[3], p[1]])
	# 8 corner triangles
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				faces.append([Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)), Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)), Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z)])
	var uv_off := Vector2(_rng.randf(), _rng.randf())
	for f in faces:
		var pts: Array = []
		for p in f:
			pts.append(c + basis * p)
		var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		# outward: compare with direction from centre
		var mid := Vector3.ZERO
		for p in pts:
			mid += p
		mid /= pts.size()
		if n.dot(mid - c) < 0:
			pts.reverse()
			n = -n
		var tris := [[0, 1, 2]] if pts.size() == 3 else [[0, 1, 2], [0, 2, 3]]
		for t in tris:
			# Godot front faces are clockwise seen from outside
			for k in [t[0], t[2], t[1]]:
				var p: Vector3 = pts[k]
				st.set_normal(n)
				st.set_uv(_box_uv(p - Vector3(c.x, 0, c.z), n) if local_uv else _box_uv(p, n) + uv_off)
				st.set_color(_grime(p))
				st.add_vertex(p)

## Strut between two points (square section), for frame diagonals.
func _strut(st: SurfaceTool, a: Vector3, b: Vector3, t: float) -> void:
	var d := b - a
	var len := d.length()
	var mid := (a + b) / 2.0
	# diagonal lies in the YZ plane: roll about X
	var ang := atan2(d.z, d.y)
	var basis := Basis(Vector3(1, 0, 0), ang)
	var tmp := _st()
	_cbox(tmp, Vector3.ZERO, Vector3(t, len, t), 0.004)
	var arr := tmp.commit_to_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in vs.size():
		var p := mid + basis * vs[i]
		st.set_normal(basis * ns[i])
		st.set_uv(uvs[i])
		st.set_color(_grime(p))
		st.add_vertex(p)

func _box_uv(p: Vector3, n: Vector3) -> Vector2:
	var an := n.abs()
	if an.x >= an.y and an.x >= an.z:
		return Vector2(p.z, -p.y)
	if an.y >= an.z:
		return Vector2(p.x, p.z)
	return Vector2(p.x, -p.y)

## Vertex colour: floor grime and scuffing in the bottom 40 cm.
func _grime(p: Vector3) -> Color:
	var g := clampf(p.y / 0.4, 0.0, 1.0)
	var v := lerpf(0.62, 1.0, g)
	return Color(v, v * 0.98, v * 0.95)

# --- materials (procedural PBR textures, 512 px per metre-tile) ---------------

func _noise(seed: int, freq: float, oct := 4) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = oct
	return n

## Painted steel: paint with chips and scratches showing bare metal,
## optional teardrop slots (rack uprights). Albedo + normal + ORM.
func _metal_mat(paint: Color, seed: int, slots: bool) -> StandardMaterial3D:
	var S := 512
	var alb := Image.create(S, S, false, Image.FORMAT_RGB8)
	var hgt := Image.create(S, S, false, Image.FORMAT_RGB8)
	var orm := Image.create(S, S, false, Image.FORMAT_RGB8)
	var big := _noise(seed, 0.006)
	var chip := _noise(seed + 1, 0.03, 3)
	var fine := _noise(seed + 2, 0.25, 2)
	var streak := _noise(seed + 3, 0.004, 2)
	var bare := Color("8a8c8e")
	for y in S:
		for x in S:
			var fx := float(x)
			var fy := float(y)
			var nb := big.get_noise_2d(fx, fy)
			var nc := chip.get_noise_2d(fx, fy) + nb * 0.4
			var nf := fine.get_noise_2d(fx, fy)
			# vertical drips of grime
			var ns := streak.get_noise_2d(fx * 6.0, fy * 0.4)
			var scratch := absf(sin((fx * 0.7 + fy * 0.13) * 0.9 + nb * 30.0)) > 0.995 and nf > 0.1
			var is_bare := nc > 0.42 or scratch
			var col := paint.darkened(0.12 + nb * 0.15 + maxf(ns, 0.0) * 0.25).lightened(nf * 0.04)
			var h := 0.6 + nf * 0.04
			var rough := 0.62 + nb * 0.1
			var metal := 0.0
			if is_bare:
				col = bare.darkened(0.2 + nf * 0.2)
				h = 0.5
				rough = 0.45
				metal = 0.85
			elif nc > 0.36:  # rust ring around chips
				col = col.lerp(Color("6b3a1e"), 0.6)
				rough = 0.85
			alb.set_pixel(x, y, col)
			hgt.set_pixel(x, y, Color(h, h, h))
			orm.set_pixel(x, y, Color(1.0, rough, metal))
	if slots:
		# teardrop slots every 50 mm, 3 columns across 0.5 m of texture
		var px := S / 1.0   # texture spans 1 m
		for col_x in [0.0, 0.5]:
			for k in 20:
				var cx := int(col_x * px) + S
				var cy := int((k * 0.05 + 0.02) * px) + S
				for dy in range(-9, 10):
					for dx in range(-5, 6):
						var r := 5.0 if dy < 0 else 5.0 - float(dy) * 0.45
						if absf(dx) <= r and absf(dy) <= 9:
							var xx := (cx + dx) % S
							var yy := (cy + dy) % S
							alb.set_pixel(xx, yy, Color("141210"))
							hgt.set_pixel(xx, yy, Color(0.1, 0.1, 0.1))
							orm.set_pixel(xx, yy, Color(0.3, 0.9, 0.0))
	return _pbr(alb, hgt, orm, 1.0, 2.0)

func _wood_mat(seed: int) -> StandardMaterial3D:
	var S := 512
	var alb := Image.create(S, S, false, Image.FORMAT_RGB8)
	var hgt := Image.create(S, S, false, Image.FORMAT_RGB8)
	var orm := Image.create(S, S, false, Image.FORMAT_RGB8)
	var grain := _noise(seed, 0.01, 3)
	var dirt := _noise(seed + 1, 0.008, 4)
	var knot := _noise(seed + 2, 0.02, 1)
	var base := Color("9c7a52")
	for y in S:
		for x in S:
			var g := grain.get_noise_2d(float(x) * 0.15, float(y) * 3.0)
			var rings := absf(sin(g * 18.0))
			var d := dirt.get_noise_2d(float(x), float(y))
			var k := knot.get_noise_2d(float(x), float(y))
			var col := base.darkened(0.15 + rings * 0.18 + maxf(d, 0.0) * 0.45).lerp(Color("5a5348"), clampf(d * 0.8, 0.0, 0.5))
			if k > 0.75:
				col = col.darkened(0.4)
			var h := 0.55 - rings * 0.12
			alb.set_pixel(x, y, col)
			hgt.set_pixel(x, y, Color(h, h, h))
			orm.set_pixel(x, y, Color(1.0, 0.88, 0.0))
	return _pbr(alb, hgt, orm, 1.0, 3.0)

## Small white bay label with black code text, drawn as blocky digits.
func _label_mat(text: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e4e0d2")
	m.roughness = 0.6
	return m

func _pbr(alb: Image, hgt: Image, orm: Image, uv_scale: float, bump: float) -> StandardMaterial3D:
	var nrm := hgt.duplicate()
	nrm.bump_map_to_normal_map(bump)
	alb.generate_mipmaps()
	nrm.generate_mipmaps()
	orm.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(alb)
	m.vertex_color_use_as_albedo = true
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(nrm)
	m.orm_texture = ImageTexture.create_from_image(orm)
	m.roughness_texture = m.orm_texture
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_texture = m.orm_texture
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic = 1.0
	m.roughness = 1.0
	m.uv1_scale = Vector3(uv_scale, uv_scale, 1)
	return m

# --- export ------------------------------------------------------------------

func _export(root: Node3D, name: String) -> void:
	for c in root.get_children():
		c.owner = root
	var dir := "res://art/props/%s/source" % name
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_scene(root, st)
	if err == OK:
		err = doc.write_to_filesystem(st, ProjectSettings.globalize_path("%s/%s.glb" % [dir, name]))
	print("kit_build: %s -> %s (%s)" % [name, dir, error_string(err)])
	root.free()
