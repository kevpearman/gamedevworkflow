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

func _build_materials() -> void:
	_mats.floor = _mat(_tex(11, Color("5a5c70"), Color("2f3044"), 256, 0.07, 2, Color("1a1b28")), 240.0)
	_mats.wall = _mat(_tex(23, Color("474a61"), Color("23243a"), 256, 0.015, 4, Color("161826")), 240.0)
	_mats.wall_top = _mat(_tex(29, Color("2f3044"), Color("161826"), 256, 0.04), 120.0)
	_mats.pit = _mat(_tex(31, Color("23243a"), Color("0b0c14"), 256, 0.05), 120.0)
	_mats.crate = _mat(_tex(41, Color("6b573d"), Color("3a2a22"), 256, 0.05, 6, Color("2a1e18")), 120.0)
	_mats.hazard = _mat(_tex(53, Color("f2b866"), Color("a87a4a"), 256, 0.06, 0, Color.BLACK, true), 80.0)
	_mats.shutter = _mat(_tex(61, Color("a87a4a"), Color("3a2a22"), 256, 0.05, 16, Color("23243a")), 120.0)
	_mats.sealed = _mat(_tex(67, Color("e0384a"), Color("3a1018"), 256, 0.05, 16, Color("161826")), 120.0)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("ffd08a")
	lamp.emission_enabled = true
	lamp.emission = Color("f2b866")
	lamp.emission_energy_multiplier = 3.0
	_mats.lamp = lamp

# --- geometry ----------------------------------------------------------------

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
			_strip_wall(parent, r, SIDE_LIFT, _mats.wall_top)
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
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(90, 18, 24)
		mi.mesh = bm
		mi.material_override = _mats.lamp
		mi.position = Vector3(p.x, y, BACK_FACE / s + 12)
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
	var props := []
	for r: Rect2 in room.get("walls", []):
		props.append({"rect": r, "node": _box(_root, r, CRATE_LIFT, _mats.crate)})
	for r: Rect2 in room.get("low", []):
		props.append({"rect": r, "node": _box(_root, r, LOW_LIFT, _mats.hazard)})
	var shutters := []
	var probe := SliceRoom.new("probe", room)
	for d in room.get("doors", []):
		var g := SliceRoom.door_rect(d.side)
		var mat: Material = _mats.sealed if d.get("sealed", false) else _mats.shutter
		var node: MeshInstance3D
		if d.side == "north":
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
		p.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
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
		p.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var e := _save_cropped(await _pair(out_dir), out_dir, "prop_%d" % i)
		var r: Rect2 = p.rect
		e.sort_y = r.end.y
		e.rect = [r.position.x, r.position.y, r.size.x, r.size.y]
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
