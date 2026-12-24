extends Node

## Room bake: builds every slice room in 3D from its data (SliceFloor) and
## renders it from the courier's camera (orthographic, 35 degrees down), at
## 1440p scale, so rooms and characters share one look and one light rig.
##
## Mapping (game px at 1080p = world units): a floor point at screen (x, y)
## sits at world X = x, Z = y / sin(elev). Height Y lifts it up the screen by
## Y * cos(elev). So the 2D collision rects ARE the 3D footprints.
##
## Output per room in art/rooms/<id>/ (build artifacts, D9: re-bake, never edit):
##   bg.png / bg_n.png         floor, walls, pits, door gaps (+ prop shadows)
##   prop_<i>.png / _n.png     each wall/low rect as its own sprite, for y-sort
##   shutter_<side>.png / _n   the closed door for each doorway
##   room_meta.json            offsets and sort lines for the game
## Normal maps here are geometric only; bake/room/add_detail_normals.py adds
## surface detail from the colour pass afterwards.
##
## Run (needs a display):
##   xvfb-run -a -s "-screen 0 2560x1440x24" ./Godot_v4.7.2-stable_linux.x86_64 \
##       --rendering-driver opengl3 res://bake/room/room_bake.tscn
##   python3 bake/room/add_detail_normals.py

const ELEV_DEG := 35.0                 # must match bake/sprite/courier_tripo_topdown.json
const RENDER := Vector2i(2560, 1440)   # 1440p; the game draws it at 0.75
const BACK_FACE := 230.0               # SliceRoom.WALL_TOP: back wall face height on screen
const SIDE_LIFT := 40.0                # side/south walls: low, so they read as strips
const CRATE_LIFT := 110.0              # visible face height of a full "wall" prop
const LOW_LIFT := 46.0                 # railings and counters
const NORMAL_SHADER := "res://shaders/view_normal.gdshader"

var s := sin(deg_to_rad(ELEV_DEG))
var c := cos(deg_to_rad(ELEV_DEG))
var _vp: SubViewport
var _cam: Camera3D
var _root: Node3D
var _normal_mat: ShaderMaterial
var _mats := {}
var _model_cache := {}

## Tripo props (art/props/<name>/source/<name>.glb). Rooms pick them per
## rect through "skins" (SliceFloor); "tile" repeats the model along a long
## thin rect (railing runs, counter rows) instead of stretching it.
const PX_PER_M := 128.0                # world units per metre (courier 1.8 m)
const MODELS := {
	"crate": {"h_m": 1.1},
	"crate_stack": {"h_m": 1.8},
	"railing": {"h_m": 1.0, "tile": true},
	"counter": {"h_m": 1.0, "tile": true},
	"terminal_security": {"h_m": 1.5},
	"wall_lamp": {"h_m": 0.75},
	"vending": {"h_m": 1.9},
	"pillar": {"h_m": 2.6},
	"sign": {"h_m": 0.9},
	"electrical_box": {"h_m": 0.8},
	"junction_box": {"h_m": 0.7},
	"roller_door": {"h_m": 3.0},
	"pipes": {"h_m": 1.2},
	"forklift": {"h_m": 2.2},
	"junk_pile": {"h_m": 0.5},
	"drums": {"h_m": 1.0},
	"box_load": {"h_m": 1.1},
	"xray_tunnel": {"h_m": 2.0},   # Tripo model is 1:1 long; stretch Z x1.5 for 3 m
	"rack": {"h_m": 3.0},          # kit prop (bake/kit), not Tripo
	"pallet": {"h_m": 0.144},      # kit prop (bake/kit), not Tripo
}

func _ready() -> void:
	_normal_mat = ShaderMaterial.new()
	_normal_mat.shader = load(NORMAL_SHADER)
	_normal_mat.set_shader_parameter("topdown", true)
	_normal_mat.set_shader_parameter("elev_deg", ELEV_DEG)
	_build_materials()
	_setup_viewport()
	var plan := SliceFloor.rooms()
	for rid in plan:
		await _bake_room(rid, plan[rid])
	print("room_bake: done")
	get_tree().quit()

# --- setup -------------------------------------------------------------------

func _setup_viewport() -> void:
	_vp = SubViewport.new()
	_vp.size = RENDER
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a4a4b4")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	# Soft overhead fill so tops read lighter than faces. The mood lighting is
	# live 2D lights in game, not this.
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("d8d4e0")
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 6000.0
	_vp.add_child(sun)
	sun.rotation = Vector3(deg_to_rad(-62), deg_to_rad(-20), 0)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.size = 1080.0
	_cam.near = 10.0
	_cam.far = 12000.0
	_cam.current = true
	_vp.add_child(_cam)
	_cam.rotation = Vector3(-deg_to_rad(ELEV_DEG), 0, 0)
	# Screen centre (960, 540) is the floor point X=960, Z=540/s.
	var centre := Vector3(960.0, 0.0, 540.0 / s)
	_cam.position = centre + _cam.basis.z * 5000.0

func _tex(seed: int, base: Color, dark: Color, size := 256, freq := 0.02, lines := 0, line_col := Color.BLACK, stripes := false) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = 4
	var img := n.get_seamless_image(size, size)
	img.convert(Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var v := img.get_pixel(x, y).r
			var col := dark.lerp(base, clampf(v * 1.4 - 0.2, 0.0, 1.0))
			if stripes and int((x + y) / (size / 8.0)) % 2 == 0:
				col = Color("2a2418").lerp(col, 0.25)
			if lines > 0 and (x % (size / lines) < 2 or y % (size / lines) < 2):
				col = col.lerp(line_col, 0.6)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _mat(tex: Texture2D, scale_px: float, emissive := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / scale_px
	m.roughness = 0.9
	if emissive != Color.BLACK:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = 2.0
	return m

## A Poly Haven texture set (art/textures/polyhaven/<name>/), tiled every
## `scale_px` world units, optionally tinted. Loaded straight from the files so
## the bake doesn't depend on Godot's import step.
func _ph(name: String, scale_px: float, tint := Color.WHITE, rough := 0.85) -> StandardMaterial3D:
	var dir := ProjectSettings.globalize_path("res://art/textures/polyhaven/%s/" % name)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(Image.load_from_file(dir + "%s_diff_1k.jpg" % name))
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(Image.load_from_file(dir + "%s_nor_gl_1k.jpg" % name))
	m.normal_scale = 1.2
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / scale_px
	m.roughness = rough
	return m

func _build_materials() -> void:
	_mats.floor = _ph("garage_floor", 420.0, Color("8e98b4"))
	_mats.wall = _ph("factory_wall", 360.0, Color("8a8ca8"))
	_mats.wall_top = _ph("concrete_wall_003", 240.0, Color("9a9cb0"))
	_mats.cap = _ph("metal_plate", 90.0, Color("d8d4cc"), 0.35)
	_mats.pit = _ph("rough_concrete", 260.0, Color("3a3a48"))
	_mats.crate = _ph("container_side", 300.0, Color("8c8a86"))
	_mats.hazard = _mat(_tex(53, Color("f2b866"), Color("a87a4a"), 256, 0.06, 0, Color.BLACK, true), 80.0)
	_mats.shutter = _ph("worn_shutter", 260.0, Color("d0b090"))
	_mats.sealed = _ph("painted_metal_shutter", 260.0, Color("e07070"))
	_mats.metal = _ph("metal_plate", 200.0, Color("9a96a8"), 0.5)
	_mats.pipe = _ph("metal_plate", 120.0, Color("a07858"), 0.45)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("ffd08a")
	lamp.emission_enabled = true
	lamp.emission = Color("f2b866")
	lamp.emission_energy_multiplier = 3.0
	_mats.lamp = lamp
	var housing := StandardMaterial3D.new()
	housing.albedo_color = Color("24242e")
	housing.metallic = 0.6
	housing.roughness = 0.4
	_mats.housing = housing
	_mats.pillar = _ph("metal_plate", 160.0, Color("9294a4"), 0.5)
	var panel := StandardMaterial3D.new()
	panel.albedo_color = Color("0b0c14")
	panel.roughness = 0.3
	_mats.panel = panel

# --- geometry ----------------------------------------------------------------

func _glow_mat(col: Color, energy: float, albedo: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m

## A fresh instance of a Tripo prop and its local bounds (cached per model).
func _load_model(name: String) -> Array:
	if not _model_cache.has(name):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var path := ProjectSettings.globalize_path("res://art/props/%s/source/%s.glb" % [name, name])
		if doc.append_from_file(path, st) != OK:
			push_error("room_bake: can't load model " + path)
			return []
		var scene: Node3D = doc.generate_scene(st)
		var box := AABB()
		var first := true
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).get_aabb()
			b = (mi as MeshInstance3D).transform * b
			box = b if first else box.merge(b)
			first = false
		_model_cache[name] = [scene, box]
	var e: Array = _model_cache[name]
	return [(e[0] as Node3D).duplicate(), e[1]]

## Places model `name` on the floor so it fills screen rect r (its footprint).
## Picks the yaw (0 or 90) that fits best; tiles along the long side if the
## model is a tiling one. Returns the holder node (one prop sprite).
func _model(parent: Node3D, r: Rect2, name: String, opts: Dictionary = {}) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	var spec: Dictionary = MODELS.get(name, {})
	var rx := r.size.x
	var rz := r.size.y / s
	var probe := _load_model(name)
	if probe.is_empty():
		return holder
	var box: AABB = probe[1]
	(probe[0] as Node).free()
	var best_yaw := 0.0
	var best := -1.0
	for yaw in [0.0, 90.0]:
		var mx := box.size.x if yaw == 0.0 else box.size.z
		var mz := box.size.z if yaw == 0.0 else box.size.x
		var k: float
		if spec.get("tile", false):
			var cross_r := minf(rx, rz)
			var cross_m := mz if rx >= rz else mx
			k = cross_r / cross_m
		else:
			k = minf(rx / mx, rz / mz)
		if opts.has("yaw"):
			if float(opts.yaw) == yaw:
				best = k
				best_yaw = yaw
		elif k > best:
			best = k
			best_yaw = yaw
	# Real-world size (all props share the courier's scale); the data rect
	# should match the footprint, and a mismatch is reported, not hidden.
	var k: float = float(spec.get("h_m", 1.0)) * PX_PER_M / box.size.y
	if opts.has("height"):
		k = float(opts.height) / box.size.y
	var centers: Array[Vector3] = []
	var cx := r.get_center().x
	var cz := r.get_center().y / s
	if spec.get("tile", false):
		var along_x := rx >= rz
		var m_long := (box.size.x if best_yaw == 0.0 else box.size.z) if along_x else (box.size.z if best_yaw == 0.0 else box.size.x)
		var long_r := rx if along_x else rz
		var n := maxi(1, roundi(long_r / (m_long * k)))
		for i in n:
			var t := (float(i) + 0.5) / float(n) - 0.5
			centers.append(Vector3(cx + t * long_r, 0, cz) if along_x else Vector3(cx, 0, cz + t * long_r))
	else:
		var fx := (box.size.x if best_yaw == 0.0 else box.size.z) * k
		var fz := (box.size.z if best_yaw == 0.0 else box.size.x) * k * s
		if not opts.has("height") and not opts.get("anchor_back", false) and (absf(fx - r.size.x) > 12 or absf(fz - r.size.y) > 12):
			print("room_bake: note: %s footprint %.0fx%.0f vs rect %.0fx%.0f" % [name, fx, fz, r.size.x, r.size.y])
		if opts.get("anchor_back", false):
			var depth := (box.size.z if best_yaw == 0.0 else box.size.x) * k * float(opts.get("squash", Vector3.ONE).z)
			cz = r.position.y / s + depth / 2.0
		centers.append(Vector3(cx, float(opts.get("lift", 0.0)), cz))
	var sq: Vector3 = opts.get("squash", Vector3.ONE)
	for ctr in centers:
		var inst: Node3D = _load_model(name)[0]
		if opts.has("stretch_w"):
			_stretch_middle(inst, box, float(opts.stretch_w) / (k * sq.x))
		inst.scale = Vector3.ONE * k * sq
		inst.rotation_degrees.y = best_yaw
		var off := inst.basis * (box.get_center() * k)
		inst.position = Vector3(ctr.x - off.x, ctr.y - box.position.y * k, ctr.z - off.z)
		holder.add_child(inst)
	return holder

## Widens a model to `width` (model units) by stretching only its middle
## band along X, so frame corners, bolts and tape keep their shape.
func _stretch_middle(inst: Node3D, box: AABB, width: float) -> void:
	var cx := box.get_center().x
	var half := box.size.x / 2.0
	var keep := minf(half * 0.32, box.size.y * 0.3)    # corner band kept rigid
	var inner := half - keep
	var new_inner := maxf(width / 2.0 - keep, inner)
	var f := new_inner / inner
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = (mi as MeshInstance3D).mesh
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var arrays := src.surface_get_arrays(si)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var x := v[i].x - cx
				if absf(x) <= inner:
					x *= f
				else:
					x = signf(x) * (new_inner + absf(x) - inner)
				v[i].x = x + cx
			arrays[Mesh.ARRAY_VERTEX] = v
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(si, src.surface_get_material(si))
		(mi as MeshInstance3D).mesh = out

func _skinned(r: Rect2, sk: Variant) -> Node3D:
	if sk is Dictionary:
		return _model(_root, r, sk.model, sk)
	return _model(_root, r, sk)

static func _cast(n: Node, mode: int) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = mode
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = mode

static func _skin(room: Dictionary, kind: String, i: int) -> Variant:
	var list: Array = room.get("skins", {}).get(kind, [])
	return list[i] if i < list.size() else null

## A box whose floor footprint is the screen rect r, rising `lift` screen px.
func _box(parent: Node3D, r: Rect2, lift: float, mat: Material, z_extra := 0.0) -> MeshInstance3D:
	var h := lift / c
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(r.size.x, h, r.size.y / s + z_extra)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = Vector3(r.get_center().x, h / 2.0, r.get_center().y / s - z_extra / 2.0)
	parent.add_child(mi)
	return mi

## A wall seen from the side or south: its TOP must cover screen rect r, so
## its footprint shifts down by its own lift.
func _strip_wall(parent: Node3D, r: Rect2, lift: float, mat: Material) -> MeshInstance3D:
	return _box(parent, Rect2(r.position + Vector2(0, lift), r.size), lift, mat)

## A side or front wall, seen only from above: a concrete body, a steel
## capping beam along the room-side edge with rivets, and a dark outer
## half, so the top reads as a thick built wall rather than a flat band.
func _side_wall(parent: Node3D, r: Rect2) -> void:
	_strip_wall(parent, r, SIDE_LIFT, _mats.wall_top)
	var vertical := r.size.x == SliceRoom.WALL
	var W := SliceRoom.SIZE
	var cap: Rect2
	var outer: Rect2
	if vertical:
		var inner_left := r.position.x < W.x / 2.0      # west wall: room is to its right
		cap = Rect2(r.end.x - 22 if inner_left else r.position.x, r.position.y, 22, r.size.y)
		outer = Rect2(r.position.x if inner_left else r.end.x - 22, r.position.y, 22, r.size.y)
	else:
		cap = Rect2(r.position.x, r.position.y, r.size.x, 18)
		outer = Rect2(r.position.x, r.end.y - 22, r.size.x, 22)
	_strip_wall(parent, cap, SIDE_LIFT + 12.0, _mats.cap)
	_strip_wall(parent, outer, SIDE_LIFT + 2.0, _mats.housing)
	# rivets along the beam
	var n := int((r.size.y if vertical else r.size.x) / 56.0)
	for i in n:
		var t := (float(i) + 0.5) / float(n)
		var p := Vector2(cap.get_center().x, r.position.y + t * r.size.y) if vertical else Vector2(r.position.x + t * r.size.x, cap.get_center().y)
		_strip_wall(parent, Rect2(p - Vector2(4, 3), Vector2(8, 6)), SIDE_LIFT + 16.0, _mats.metal)

## The back wall: front face bottom on screen row BACK_FACE, top off screen.
func _back_wall(parent: Node3D, r: Rect2) -> void:
	var depth := 80.0
	var h := (BACK_FACE + 120.0) / c
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(r.size.x, h, depth)
	mi.mesh = bm
	mi.material_override = _mats.wall
	mi.position = Vector3(r.get_center().x, h / 2.0, BACK_FACE / s - depth / 2.0)
	parent.add_child(mi)

## The floor is a thick slab cut into rects around the pits, so a pit shows
## its far side going down into the dark.
func _floor(parent: Node3D, pits: Array) -> void:
	var pieces: Array[Rect2] = [Rect2(-300, -300, 1920 + 600, 1080 + 600)]
	for p: Rect2 in pits:
		var next: Array[Rect2] = []
		for r in pieces:
			next.append_array(_subtract(r, p))
		pieces = next
	for r in pieces:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(r.size.x, 600, r.size.y / s)
		mi.mesh = bm
		mi.material_override = _mats.floor
		mi.position = Vector3(r.get_center().x, -300, r.get_center().y / s)
		parent.add_child(mi)
	# Dark liner on each pit's far wall, so the shaft reads as a drop.
	for p: Rect2 in pits:
		var liner := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(p.size.x, 600, 4)
		liner.mesh = lm
		liner.material_override = _mats.pit
		liner.position = Vector3(p.get_center().x, -301, p.position.y / s + 3)
		parent.add_child(liner)

static func _subtract(r: Rect2, h: Rect2) -> Array[Rect2]:
	if not r.intersects(h):
		return [r]
	var out: Array[Rect2] = []
	var i := r.intersection(h)
	if i.position.y > r.position.y:
		out.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
	if i.end.y < r.end.y:
		out.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
	if i.position.x > r.position.x:
		out.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
	if i.end.x < r.end.x:
		out.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return out

func _border(parent: Node3D, room: Dictionary) -> void:
	var sides := {}
	for d in room.get("doors", []):
		sides[d.side] = true
	var probe := SliceRoom.new("probe", room)
	for r: Rect2 in probe._border_pieces(sides):
		if r.position.y == 0.0 and r.size.y == SliceRoom.WALL_TOP:
			_back_wall(parent, r)
		elif r.size.x == SliceRoom.WALL or r.size.y == SliceRoom.WALL:
			_side_wall(parent, r)
		else:
			_back_wall(parent, r)
	probe.free()
	# The floor beyond a north doorway is dark: leave it to the clear colour.

func _lamps(parent: Node3D, room: Dictionary) -> void:
	for l in room.get("lights", []):
		if l.get("fixture", "") != "wall_lamp":
			continue
		var p := Vector2(l.pos.x, l.get("fixture_y", l.pos.y))
		var y := (BACK_FACE - p.y) / c          # height on the wall face for screen row p.y
		var face_z := BACK_FACE / s
		# Tripo wall lamp, back plate flat on the wall face, centred on the row.
		_model(parent, Rect2(p.x - 40, BACK_FACE, 80, 10), "wall_lamp",
			{"height": 96.0, "yaw": 0.0, "anchor_back": true, "lift": y - 48.0})

## Wall dressing: base trim, pipe runs and conduits on the back wall, door
## frames, and lit signs. Keeps the walls from reading as flat texture.
func _dress(parent: Node3D, room: Dictionary) -> void:
	var face_z := BACK_FACE / s
	var gaps := []                       # x ranges to keep clear (north doors)
	for d in room.get("doors", []):
		if d.side == "north":
			var g := SliceRoom.door_rect("north")
			gaps.append(Vector2(g.position.x - 30, g.end.x + 30))
	var runs := _runs(0.0, 1920.0, gaps)
	for r in runs:
		# base trim: a metal kick plate along the foot of the wall
		_slab(parent, Vector3((r.x + r.y) / 2.0, 14.0 / c, face_z + 8), Vector3(r.y - r.x, 28.0 / c, 16), _mats.metal)
		# two pipe runs high on the wall
		for row in [18.0, 34.0]:
			_pipe(parent, Vector3((r.x + r.y) / 2.0, (BACK_FACE - row) / c, face_z + 14), r.y - r.x, 8.0 if row < 25 else 5.0, Vector3(0, 0, PI / 2))
	# steel pillars: wall corners plus a few between, clear of doors/signs/lamps
	var pillars: Array[float] = []
	for px in [84.0, 330.0, 600.0, 1320.0, 1590.0, 1836.0]:
		var ok := true
		for g in gaps:
			if px > g.x - 40 and px < g.y + 40:
				ok = false
		for l in room.get("lights", []):
			if l.get("fixture", "") == "wall_lamp" and absf(px - l.pos.x) < 90:
				ok = false
		for sg in room.get("signs", []):
			if absf(px - sg.pos.x) < float(sg.get("width", 360)) / 2.0 + 60.0:
				ok = false
		for wp in room.get("wall_props", []):
			if absf(px - float(wp.x)) < 110:
				ok = false
		if ok:
			pillars.append(px)
	var wall_h := (BACK_FACE + 120.0) / c
	for px in pillars:
		_model(parent, Rect2(px - 50, BACK_FACE, 100, 10), "pillar",
			{"yaw": 0.0, "anchor_back": true, "squash": Vector3(0.62, 1.0, 0.5)})
	# wall-mounted props (junction boxes ...) at their x, centred on a row
	for wp in room.get("wall_props", []):
		var wy := (BACK_FACE - float(wp.get("row", 150))) / c
		var hh := float(MODELS[wp.model].h_m) * PX_PER_M
		_model(parent, Rect2(float(wp.x) - 40, BACK_FACE, 80, 10), wp.model,
			{"yaw": 0.0, "anchor_back": true, "lift": wy - hh / 2.0, "squash": Vector3(1, 1, 0.6)})
	# vertical conduits, skipping doors, lamps and pillars
	var x := 240.0
	while x < 1800.0:
		var clear := true
		for g in gaps:
			if x > g.x - 40 and x < g.y + 40:
				clear = false
		for l in room.get("lights", []):
			if l.get("fixture", "") == "wall_lamp" and absf(x - l.pos.x) < 110:
				clear = false
		for sg in room.get("signs", []):
			if absf(x - sg.pos.x) < float(sg.get("width", 360)) / 2.0 + 20.0:
				clear = false
		for px in pillars:
			if absf(x - px) < 80:
				clear = false
		for wp in room.get("wall_props", []):
			if absf(x - float(wp.x)) < 70:
				clear = false
		if clear:
			_pipe(parent, Vector3(x, BACK_FACE / c / 2.0, face_z + 10), BACK_FACE / c, 6.0, Vector3.ZERO)
		x += 330.0
	# door frames
	for d in room.get("doors", []):
		var g := SliceRoom.door_rect(d.side)
		if d.side == "north":
			for px in [g.position.x - 18, g.end.x + 18]:
				_slab(parent, Vector3(px, BACK_FACE / c / 2.0 + 40, face_z + 6), Vector3(36, BACK_FACE / c + 80, 24), _mats.metal)
		elif d.side == "east" or d.side == "west":
			for py in [g.position.y - 12, g.end.y + 12]:
				_strip_wall(parent, Rect2(g.position.x - 6, py - 12, g.size.x + 12, 24), SIDE_LIFT + 26.0, _mats.metal)
	# lit signs on the back wall
	for sg in room.get("signs", []):
		var p: Vector2 = sg.pos
		var y := (BACK_FACE - p.y) / c
		var w := float(sg.get("width", 360))
		var hgt := 70.0 / c
		# Tripo lightbox, stretched in the middle to the sign's width.
		var kk := float(MODELS.sign.h_m) * PX_PER_M
		_model(parent, Rect2(p.x - w / 2.0, BACK_FACE, w, 10), "sign",
			{"yaw": 0.0, "anchor_back": true, "lift": y - kk / 2.0, "squash": Vector3(1, 1, 0.45), "stretch_w": w + 50.0})
		var lab := Label3D.new()
		lab.text = sg.text
		lab.font_size = int(sg.get("size", 56))
		lab.pixel_size = 1.0
		lab.outline_size = 0
		lab.modulate = (sg.color as Color).darkened(0.35)
		lab.shaded = false
		lab.double_sided = false
		lab.position = Vector3(p.x, y - 4, face_z + 0.33 * float(MODELS.sign.h_m) * PX_PER_M / 0.52 * 0.45 + 3)
		parent.add_child(lab)

func _runs(a: float, b: float, gaps: Array) -> Array:
	var out := [Vector2(a, b)]
	for g in gaps:
		var next := []
		for r in out:
			if g.y <= r.x or g.x >= r.y:
				next.append(r)
				continue
			if g.x > r.x:
				next.append(Vector2(r.x, g.x))
			if g.y < r.y:
				next.append(Vector2(g.y, r.y))
		out = next
	return out

func _slab(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

func _pipe(parent: Node3D, pos: Vector3, length: float, radius: float, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = _mats.pipe
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)

# --- passes ------------------------------------------------------------------

func _grab() -> Image:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img

func _set_normals(on: bool) -> void:
	for mi in _root.find_children("*", "GeometryInstance3D", true, false):
		if not mi.has_meta("mat"):
			mi.set_meta("mat", mi.material_override)
		var m: Material = _normal_mat if on else mi.get_meta("mat")
		if mi is MeshInstance3D:
			mi.material_override = m

	_vp.msaa_3d = Viewport.MSAA_DISABLED if on else Viewport.MSAA_4X

func _pair(path: String) -> Dictionary:
	_set_normals(false)
	var col := await _grab()
	_set_normals(true)
	var nrm := await _grab()
	_set_normals(false)
	return {"col": col, "nrm": nrm}

func _save_cropped(pair: Dictionary, out_dir: String, name: String) -> Dictionary:
	var col: Image = pair.col
	var used := col.get_used_rect()
	if used.size.x == 0:
		return {}
	var nrm: Image = pair.nrm.get_region(used)
	# Normal pass alpha: copy the colour pass's coverage.
	var cc := col.get_region(used)
	for y in used.size.y:
		for x in used.size.x:
			var n := nrm.get_pixel(x, y)
			nrm.set_pixel(x, y, Color(n.r, n.g, n.b, cc.get_pixel(x, y).a))
	cc.save_png(ProjectSettings.globalize_path(out_dir + name + ".png"))
	nrm.save_png(ProjectSettings.globalize_path(out_dir + name + "_n.png"))
	return {"file": name + ".png", "normal": name + "_n.png", "offset": [used.position.x, used.position.y]}

func _bake_room(rid: String, room: Dictionary) -> void:
	var out_dir := "res://art/rooms/%s/" % rid
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	_root = Node3D.new()
	_vp.add_child(_root)
	var bg := Node3D.new()
	_root.add_child(bg)
	_floor(bg, room.get("pits", []))
	_border(bg, room)
	_lamps(bg, room)
	_dress(bg, room)
	var props := []
	var walls: Array = room.get("walls", [])
	for i in walls.size():
		var r: Rect2 = walls[i]
		var sk: Variant = _skin(room, "walls", i)
		props.append({"rect": r, "node": _skinned(r, sk) if sk != null else _box(_root, r, CRATE_LIFT, _mats.crate)})
	var lows: Array = room.get("low", [])
	for i in lows.size():
		var r: Rect2 = lows[i]
		var sk: Variant = _skin(room, "low", i)
		props.append({"rect": r, "node": _skinned(r, sk) if sk != null else _box(_root, r, LOW_LIFT, _mats.hazard)})
	if room.has("terminal") and room.get("skins", {}).has("terminal"):
		var tp: Vector2 = room.terminal
		var tr := Rect2(tp.x - 44, tp.y - 78, 88, 78)
		props.append({"rect": tr, "tag": "terminal", "node": _model(_root, tr, room.skins.terminal, {"yaw": 0.0})})
	var shutters := []
	var probe := SliceRoom.new("probe", room)
	for d in room.get("doors", []):
		var g := SliceRoom.door_rect(d.side)
		var mat: Material = _mats.sealed if d.get("sealed", false) else _mats.shutter
		var node: Node3D
		if d.side == "north" and d.get("sealed", false):
			# Tripo roller door; its frame and control box sit around the gap.
			node = _model(_root, Rect2(g.position.x - 30, BACK_FACE - 50 * s, g.size.x + 60, 10), "roller_door",
				{"yaw": 0.0, "anchor_back": true, "height": float(MODELS.roller_door.h_m) * PX_PER_M, "squash": Vector3(1.15, 1, 0.5)})
		elif d.side == "north":
			node = MeshInstance3D.new()
			var h := (BACK_FACE + 120.0) / c
			var bm := BoxMesh.new()
			bm.size = Vector3(g.size.x, h, 40)
			node.mesh = bm
			node.material_override = mat
			node.position = Vector3(g.get_center().x, h / 2.0, BACK_FACE / s - 30)
			_root.add_child(node)
		else:
			node = _strip_wall(_root, g, SIDE_LIFT + 30.0, mat)
		shutters.append({"side": d.side, "node": node})
	probe.free()
	await get_tree().process_frame

	var meta := {"_doc": "Written by bake/room/room_bake.gd. Do not edit; re-bake.",
		"room": rid, "elev_deg": ELEV_DEG, "render_scale": float(RENDER.y) / 1080.0,
		"props": [], "shutters": []}
	# Background: props cast shadows but aren't drawn; shutters hidden (open).
	for p in props:
		_cast(p.node, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	for sh in shutters:
		sh.node.visible = false
	_vp.transparent_bg = false
	var bgp := await _pair(out_dir)
	bgp.col.save_png(ProjectSettings.globalize_path(out_dir + "bg.png"))
	bgp.nrm.save_png(ProjectSettings.globalize_path(out_dir + "bg_n.png"))
	meta.bg = {"file": "bg.png", "normal": "bg_n.png"}
	_vp.transparent_bg = true
	# Each prop alone (its shadow is already on the floor).
	bg.visible = false
	for p in props:
		p.node.visible = false
	for i in props.size():
		var p: Dictionary = props[i]
		p.node.visible = true
		_cast(p.node, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var e := _save_cropped(await _pair(out_dir), out_dir, "prop_%d" % i)
		var r: Rect2 = p.rect
		e.sort_y = r.end.y
		e.rect = [r.position.x, r.position.y, r.size.x, r.size.y]
		if p.has("tag"):
			e.tag = p.tag
		meta.props.append(e)
		p.node.visible = false
	for sh in shutters:
		sh.node.visible = true
		var e := _save_cropped(await _pair(out_dir), out_dir, "shutter_" + sh.side)
		e.side = sh.side
		meta.shutters.append(e)
		sh.node.visible = false
	var f := FileAccess.open(out_dir + "room_meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "  ") + "\n")
	f.close()
	print("room_bake: %s: bg + %d props + %d shutters" % [rid, props.size(), shutters.size()])
	_root.queue_free()
	await get_tree().process_frame
