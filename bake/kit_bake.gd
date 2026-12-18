extends Node

## R11 first test: the environment kit bake.
##
## Builds each kit piece as simple 3D geometry, entirely from this file, then
## renders it side-on with a fixed orthographic camera, twice: a lit colour
## pass and a height pass. bake/build_kit_atlas.py turns the renders into the
## tile atlases (smooth and hard-pixel) the game uses.
##
## Units: 1 unit = 1 game pixel. TILE units = one tile. Each piece sits with
## its bottom-left corner at the origin, its face toward +z (the camera).
## Tiling edges match because the geometry repeats exactly at the tile
## boundary (half a seam on each side), not because an image was blended.
##
## Run: xvfb-run -a ./Godot... --rendering-driver opengl3 res://bake/kit_bake.tscn

const TILE := 32
const SS := 4                       # supersample: render 4 px per game pixel
const OUT_DIR := "res://art/kit/raw/"

# Palette (docs/ART-DIRECTION.md). Base colours only; the 2D lights add the
# amber and cyan in game.
const C_DARK0 := Color("0B0C14")
const C_DARK1 := Color("161826")
const C_DARK2 := Color("23243A")
const C_DARK3 := Color("2F3044")
const C_CONC0 := Color("474A61")
const C_CONC1 := Color("6E7088")
const C_CONC2 := Color("A9A8B8")
const C_RUST0 := Color("3A2A22")
const C_RUST1 := Color("6B573D")
const C_BRASS := Color("A87A4A")

## name: [width in tiles, height in tiles, builder]
var PIECES := {
	"wall": [2, 2, _build_wall],
	"wainscot": [1, 2, _build_wainscot],
	"slab": [1, 1, _build_slab],
	"floor": [1, 1, _build_floor],
	"window": [3, 3, _build_window],
	"pillar": [1, 3, _build_pillar],
	"duct": [2, 1, _build_duct],
}

var _vp: SubViewport
var _root: Node3D
var _cam: Camera3D
var _height_mat: ShaderMaterial
var _mats := {}

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_make_materials()
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_run()

func _run() -> void:
	var meta := {"tile": TILE, "supersample": SS, "pieces": {}}
	for pname in PIECES:
		var spec: Array = PIECES[pname]
		var w: int = spec[0]
		var h: int = spec[1]
		_setup_scene(w, h)
		(spec[2] as Callable).call()
		for i in 6:
			await RenderingServer.frame_post_draw
		_save(pname + "_color.png")
		_swap_height(_root)
		for i in 4:
			await RenderingServer.frame_post_draw
		_save(pname + "_height.png")
		meta["pieces"][pname] = {"w": w, "h": h}
	var f := FileAccess.open(OUT_DIR + "pieces.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "  "))
	f.close()
	print("kit_bake: done, %d pieces" % PIECES.size())
	get_tree().quit()

func _save(fname: String) -> void:
	var img := _vp.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + fname))
	print("kit_bake: wrote %s %dx%d" % [fname, img.get_width(), img.get_height()])

# --- scene rig --------------------------------------------------------------

## One rig for every piece: fixed ortho camera, one key light from upper
## left-front, soft ambient. The base stays fairly flat on purpose: the mood
## lighting is done in game by 2D lights reading the normal map (D11).
func _setup_scene(w: int, h: int) -> void:
	if _root:
		_vp.remove_child(_root)
		_root.free()
	_root = Node3D.new()
	_vp.add_child(_root)
	_vp.size = Vector2i(w * TILE * SS, h * TILE * SS)

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.size = h * TILE
	_cam.position = Vector3(w * TILE * 0.5, h * TILE * 0.5, 200.0)
	_cam.near = 1.0
	_cam.far = 400.0
	_root.add_child(_cam)
	_cam.current = true

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40.0, -25.0, 0.0)
	key.light_energy = 0.9
	# No baked shadows: a shadow cast across one edge of a piece and not the
	# other breaks the tile seam (caught by tests/scenery_test). Depth comes
	# from the normal map under the game's 2D lights instead.
	key.shadow_enabled = false
	_root.add_child(key)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)

func _swap_height(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _height_mat
	for l in n.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false

# --- materials --------------------------------------------------------------

func _noise_tex(seed: int, freq: float, dark: Color, light: Color) -> ImageTexture:
	var nz := FastNoiseLite.new()
	nz.seed = seed
	nz.frequency = freq
	nz.fractal_octaves = 4
	# Seamless, so one tile of texture repeats exactly across tile edges.
	var img := nz.get_seamless_image(128, 128)
	img.convert(Image.FORMAT_RGB8)
	for y in img.get_height():
		for x in img.get_width():
			var v := img.get_pixel(x, y).r
			img.set_pixel(x, y, dark.lerp(light, clampf(v * 0.9 + 0.05, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _make_materials() -> void:
	_height_mat = ShaderMaterial.new()
	_height_mat.shader = load("res://shaders/height_encode.gdshader")

	var conc := StandardMaterial3D.new()
	conc.albedo_texture = _noise_tex(11, 0.035, C_DARK3, C_CONC0)
	conc.roughness = 1.0
	_mats["concrete"] = conc

	var slab := StandardMaterial3D.new()
	slab.albedo_texture = _noise_tex(23, 0.05, C_DARK1, C_DARK3)
	slab.roughness = 1.0
	_mats["slab"] = slab

	var wood := StandardMaterial3D.new()
	wood.albedo_texture = _noise_tex(37, 0.02, C_RUST0, C_RUST1)
	wood.uv1_scale = Vector3(4.0, 0.25, 1.0)     # stretched noise reads as grain
	wood.roughness = 0.8
	_mats["wood"] = wood

	_mats["seam"] = _flat(C_DARK1, 1.0, 0.0)
	_mats["hole"] = _flat(C_DARK0, 1.0, 0.0)
	_mats["brass"] = _flat(C_BRASS, 0.45, 0.6)
	_mats["gunmetal"] = _flat(C_DARK3, 0.5, 0.5)
	_mats["metal"] = _flat(C_CONC0, 0.5, 0.4)
	_mats["blind"] = _flat(C_CONC1, 0.9, 0.0)
	_mats["lip"] = _flat(C_CONC1, 0.7, 0.0)

func _flat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

# --- geometry helpers -------------------------------------------------------

## Box from a min corner (x, y, z) and size. Front face at z + size.z.
func _box(x: float, y: float, z: float, sx: float, sy: float, sz: float, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, sy, sz)
	mi.mesh = bm
	mi.material_override = _mats[mat]
	mi.position = Vector3(x + sx * 0.5, y + sy * 0.5, z + sz * 0.5)
	_root.add_child(mi)
	return mi

## Camera-facing quad whose UVs cover 0..1 over (sx, sy). With a seamless
## texture and sx = sy = TILE, the texture repeats exactly once per tile.
func _quad(x: float, y: float, z: float, sx: float, sy: float, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(sx, sy)
	mi.mesh = qm
	mi.material_override = _mats[mat]
	mi.position = Vector3(x + sx * 0.5, y + sy * 0.5, z)
	_root.add_child(mi)
	return mi

func _disc(x: float, y: float, z: float, r: float, mat: String) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.6
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = _mats[mat]
	mi.rotation_degrees = Vector3(90, 0, 0)
	mi.position = Vector3(x, y, z)
	_root.add_child(mi)

# --- kit pieces ---------------------------------------------------------------

## Cast concrete panel, 2x2 tiles, with form-tie holes. The seam is split
## across the piece edge (1 px each side), so neighbours make one 2 px groove.
func _build_wall() -> void:
	var S := TILE * 2
	_quad(0, 0, 0, S, S, "seam")
	_quad(1, 1, 1.5, S - 2, S - 2, "concrete")        # texture spans the panel once
	_box(1, 1, 0, S - 2, S - 2, 1.5, "concrete")
	for p in [Vector2(12, 12), Vector2(52, 12), Vector2(12, 52), Vector2(52, 52)]:
		_disc(p.x, p.y, 1.6, 1.1, "hole")

## Old wood panelling with a brass dado rail. Half-stiles on each edge.
func _build_wainscot() -> void:
	var H := TILE * 2
	_quad(0, 0, 0, TILE, H, "wood")
	_box(0, 0, 0, 3, H - 8, 2.5, "wood")             # left half-stile
	_box(TILE - 3, 0, 0, 3, H - 8, 2.5, "wood")      # right half-stile
	_box(0, 0, 0, TILE, 6, 3.0, "seam")              # skirting
	_box(0, H - 14, 0, TILE, 4, 2.5, "wood")         # top rail
	_box(6, 12, 0.5, TILE - 12, H - 30, 1.0, "wood") # raised field
	_box(0, H - 8, 0, TILE, 5, 4.0, "brass")         # dado rail
	_box(0, H - 3, 0, TILE, 3, 2.0, "seam")          # shadow line above rail

## Plain dark slab: ceiling, side walls and floor fill.
func _build_slab() -> void:
	_quad(0, 0, 0, TILE, TILE, "slab")

## Floor edge: worn lit lip on top of the slab.
func _build_floor() -> void:
	_quad(0, 0, 0, TILE, TILE, "slab")
	_box(0, TILE - 7, 0, TILE, 7, 3.0, "lip")
	_box(0, TILE - 2, 0, TILE, 2, 3.4, "blind")      # highlight on the edge
	_box(0, TILE - 9, 0, TILE, 2, 1.0, "seam")
	_box(TILE - 1, TILE - 7, 0, 1, 7, 3.2, "seam")   # tile joint (half)
	_box(0, TILE - 7, 0, 1, 7, 3.2, "seam")

## Window, 3x3 tiles: gunmetal casing, mullion, sill, venetian blind half
## drawn. The glass has no geometry, so it renders transparent and the
## parallax skyline shows through in game.
func _build_window() -> void:
	var W := TILE * 3
	var H := TILE * 3
	var t := 7.0
	_box(0, 0, 0, W, t + 2, 5, "gunmetal")           # bottom casing
	_box(-2, t - 1, 0, W + 4, 4, 9, "lip")           # sill
	_box(0, H - t, 0, W, t, 5, "gunmetal")           # top casing
	_box(0, 0, 0, t, H, 5, "gunmetal")
	_box(W - t, 0, 0, t, H, 5, "gunmetal")
	_box(W * 0.5 - 2, 0, 0, 4, H, 4, "gunmetal")     # mullion
	_box(t, H * 0.52, 0, W - 2 * t, 2, 4.5, "gunmetal")  # transom
	_box(t, H - t - 5, 0, W - 2 * t, 5, 6, "metal")  # blind headrail
	var y := H - t - 8.0
	while y > H * 0.56:
		var s := _box(t + 1, y, 1, W - 2 * t - 2, 2.4, 0.6, "blind")
		s.rotation_degrees = Vector3(-35, 0, 0)      # tilted slats catch the key
		y -= 4.6
	_box(t + 1, y + 1, 1, W - 2 * t - 2, 3, 1.5, "metal")  # bottom bar
	_box(W - t - 6, y - 14, 2, 1, 22, 1, "seam")     # cord

## Square concrete column. Middle tile repeats for any height.
func _build_pillar() -> void:
	# base
	_box(2, 0, 0, TILE - 4, 9, 12, "concrete")
	_box(1, 0, 0, TILE - 2, 3, 13, "seam")
	# shaft front faces, one quad per tile so the texture tiles vertically
	for r in 3:
		_quad(5, r * TILE, 10.01, TILE - 10, TILE, "concrete")
	_box(5, 0, 0, TILE - 10, TILE * 3, 10, "slab")
	_box(5, 0, 10.02, 1, TILE * 3, 0.2, "lip")       # lit arris
	# capital
	_box(2, TILE * 3 - 10, 0, TILE - 4, 7, 12, "concrete")
	_box(0, TILE * 3 - 3, 0, TILE, 3, 14, "concrete")

## Rectangular sheet-metal duct with a hanger strap. Repeats every 2 tiles.
func _build_duct() -> void:
	var W := TILE * 2
	_box(0, 7, 0, W, 19, 12, "metal")
	_box(0, 6, 0, 2, 21, 13, "gunmetal")             # half flanges
	_box(W - 2, 6, 0, 2, 21, 13, "gunmetal")
	_box(30, 5, 0, 4, 23, 13.5, "seam")              # strap
	_box(31, 26, 0, 2, TILE - 26, 2, "seam")         # hanger rod
	_box(0, 25, 0, W, 1, 12.5, "lip")                # top edge catch light
