extends Node

## R10: bakes a rigged 3D character into side-view sprite sheets.
##
## Everything comes from bake/sprite/bake_config.json. The model is either the
## built-in placeholder ("placeholder") or a res:// path to an imported
## GLB/FBX/.tscn. The harness only needs the scene to contain a Skeleton3D and
## an AnimationPlayer holding the clips named in the config, so a Meshy export
## drops in by changing one line.
##
## Per animation frame it renders, through a SubViewport at `supersample` times
## the sprite size:
##   1. a lit colour pass (amber key, cyan rim, dark ambient: ART-DIRECTION.md)
##   2. a view-space normal pass (for Godot's 2D lights)
## and turns each into a hard-pixel sheet and a smooth sheet, both snapped to
## art/palette.hex. sheet_meta.json records what the test needs to check.
##
## Scale is measured, not assumed: the model's rest-pose height is mapped to
## `figure_px`, its feet to `ground_row`. Model units never matter.
##
## Run (needs a display; see bake/sprite/README.md):
##   xvfb-run -a -s "-screen 0 640x360x24" ./Godot_v4.7.2-stable_linux.x86_64 \
##       --rendering-driver opengl3 res://bake/sprite/sprite_bake.tscn

const DEFAULT_CONFIG := "res://bake/sprite/bake_config.json"
const GLOW_SHADER := "res://shaders/glow_mask.gdshader"
const NORMAL_SHADER := "res://shaders/view_normal.gdshader"

var cfg: Dictionary
var _vp: SubViewport
var _model: Node3D
var _skel: Skeleton3D
var _ap: AnimationPlayer
var _cam: Camera3D
var _root_bone := -1
var _root_rest := Vector3.ZERO
## Facings to bake. 1 = side view (the original R10 layout, one row).
## 8 = top-down: one row per facing, 0 = east, counter-clockwise on screen
## (1 = north-east, 2 = north/away, ... 6 = south/towards camera).
var _dirs := 1

## Config path: pass `-- config=res://...` after the scene to bake another one.
static func config_path() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("config="):
			return a.substr(7)
	return DEFAULT_CONFIG

func _ready() -> void:
	print("sprite_bake: config ", config_path())
	cfg = JSON.parse_string(FileAccess.get_file_as_string(config_path()))
	_dirs = int(cfg.get("directions", 1))
	_run()

func _run() -> void:
	var cell: int = cfg["cell"]
	var ss: int = cfg["supersample"]
	_setup_viewport(cell * ss)
	_load_model()
	await _frames(3)
	var m := _measure()
	_attach_held(m)
	_place_camera(m, cell * ss)
	await _frames(2)

	var shots := []   # [{id, i}] in sheet order
	var colour := []
	for d in _dirs:
		_face(d)
		if cfg["animations"].is_empty():
			# A static prop: one frame, no rig needed.
			colour.append(await _grab())
			shots.append({"id": "still", "clip": "", "t": 0.0, "dir": d})
		for anim in cfg["animations"]:
			_show_held(anim["id"])
			if anim.has("poses"):
				for pose in anim["poses"]:
					_pose(pose["clip"], pose["t"], pose)
					colour.append(await _grab())
					shots.append({"id": anim["id"], "clip": pose["clip"], "t": pose["t"], "dir": d, "pose": pose})
				continue
			var clip: String = anim["clip"]
			assert(_ap.has_animation(clip), "model has no clip '%s'; has %s" % [clip, _ap.get_animation_list()])
			# Optional window into the clip: "start" and "span" in seconds. Frames
			# are spaced evenly across it, so a span of one loop gives a seamless cycle.
			var start := float(anim.get("start", 0.0))
			var span := float(anim.get("span", _ap.get_animation(clip).length - start))
			for i in int(anim["frames"]):
				var t := start + span * i / float(anim["frames"])
				_pose(clip, t)
				colour.append(await _grab())
				shots.append({"id": anim["id"], "clip": clip, "t": t, "dir": d})
	_swap_to_normals()
	var normal := []
	for s in shots:
		_face(s["dir"])
		_show_held(s["id"])
		_pose(s["clip"], s["t"], s.get("pose", {}))
		normal.append(await _grab())
	var glow := []
	if cfg.get("glow", false):
		_swap_to_glow()
		for s in shots:
			_face(s["dir"])
			_show_held(s["id"])
			_pose(s["clip"], s["t"], s.get("pose", {}))
			glow.append(await _grab())
	_write(shots, colour, normal, glow, m)
	get_tree().quit()

# --- scene ----------------------------------------------------------------------

func _setup_viewport(px: int) -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(px, px)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("2f3044")
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	# Warm sodium key from in front and above the figure (it faces +X).
	var key := DirectionalLight3D.new()
	key.name = "KeyAmber"
	key.light_color = Color("f2b866")
	key.light_energy = 1.2
	_vp.add_child(key)
	key.look_at_from_position(Vector3(1.0, 1.1, 0.7), Vector3.ZERO)
	# Cold cyan rim from behind the figure, catching its back edge on the camera side.
	var rim := DirectionalLight3D.new()
	rim.name = "RimCyan"
	rim.light_color = Color("3fc6d6")
	rim.light_energy = 1.8
	_vp.add_child(rim)
	rim.look_at_from_position(Vector3(-0.7, 0.3, -1.0), Vector3.ZERO)

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.current = true
	_vp.add_child(_cam)

func _load_model() -> void:
	var src: String = cfg["model"]
	if src == "placeholder":
		_model = PlaceholderHumanoid.build()
	else:
		var ps := load(src) as PackedScene
		assert(ps != null, "cannot load model " + src)
		_model = ps.instantiate()
	_vp.add_child(_model)
	_model.rotation.y = deg_to_rad(float(cfg["facing_yaw_deg"]))
	if cfg.has("metal"):
		# Bare metal has nothing to reflect in here and bakes black: "metal"
		# (0 to 1) turns it down so chrome shows its own pale colour.
		for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
			(mi.get_active_material(0) as BaseMaterial3D).metallic *= float(cfg["metal"])
	var sk := _model.find_children("*", "Skeleton3D", true, false)
	var aps := _model.find_children("*", "AnimationPlayer", true, false)
	if not sk.is_empty() and aps.is_empty() and cfg.has("extra_clips"):
		# Rigged but exported without clips: they all come from "extra_clips".
		var ap := AnimationPlayer.new()
		ap.add_animation_library(&"", AnimationLibrary.new())
		_model.add_child(ap)
		aps = [ap]
	if sk.is_empty() or aps.is_empty():
		assert(cfg["animations"].is_empty(), "model has no rig/clips but the config lists animations")
		print("sprite_bake: model %s, static prop" % src)
		return
	_skel = sk[0]
	_ap = aps[0]
	# Manual: the player never advances on its own, so a seek is a frame.
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_root_bone = _skel.find_bone(cfg.get("root_bone", ""))
	if _root_bone >= 0:
		_root_rest = _skel.get_bone_rest(_root_bone).origin
	_add_extra_clips()
	print("sprite_bake: model %s, %d bones, clips %s" % [src, _skel.get_bone_count(), _ap.get_animation_list()])

## "extra_clips": {"name": "res://clip.fbx"} adds the first animation of each
## file ("res://model.glb#clip" names one of several) to the model's player. Both sides must be imported with the same
## humanoid BoneMap (art/characters/mixamo_bone_map.tres) so their tracks
## read %GeneralSkeleton:<ProfileBone> and the rests are normalised: then a
## Mixamo clip plays on a Tripo rig with no further retargeting.
func _add_extra_clips() -> void:
	var extra: Dictionary = cfg.get("extra_clips", {})
	if extra.is_empty():
		return
	var lib := _ap.get_animation_library(&"")
	for name in extra:
		var src := (load(String(extra[name]).get_slice("#", 0)) as PackedScene).instantiate()
		var ap: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
		var which: String = extra[name].get_slice("#", 1) if "#" in extra[name] else ap.get_animation_list()[0]
		var anim: Animation = ap.get_animation(which).duplicate(true)
		anim.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(StringName(name), anim)
		src.free()

## "attach": a held weapon. Placed every frame from the hands: grip at the
## right hand, barrel along right hand -> left hand (a two-handed hold), so it
## follows any retargeted clip without per-bone offsets. "placeholder_box" is
## carried between the hands instead, and "only" lists the animations that hold it.
##
## With "bone" it's fixed to that one bone instead, for blades. "grip" (a point
## in the weapon's own space) sits at "at" (metres, in the bone's space), its
## "tip" direction points along "along", and its "edge" towards "edge_to".
## "hide" shrinks bones away, for a weapon that brings its own hand.
##
## A list of these holds several things at once, such as a sword and a pistol.
var _held: Array[Dictionary] = []      # {"at": its block, "node": Node3D}
var _metre := 1.0            # model units per metre

func _attach_held(m: Dictionary) -> void:
	var blocks: Variant = cfg.get("attach", {})
	if blocks.is_empty() or _skel == null:
		return
	_metre = float(m["height"]) / 1.8
	for at: Dictionary in (blocks if blocks is Array else [blocks]):
		for b in at.get("hide", []):
			_skel.set_bone_pose_scale(_skel.find_bone(b), Vector3.ONE * 0.001)
		var node: Node3D
		match at.get("model", "placeholder_smg"):
			"placeholder_smg":
				node = _placeholder_smg()
			"placeholder_pistol":
				node = _placeholder_pistol()
			"placeholder_box":
				node = _placeholder_box()
			_:
				node = (load(at["model"]) as PackedScene).instantiate()
		node.scale = Vector3.ONE * _metre * float(at.get("scale", 1.0))
		_vp.add_child(node)
		_held.append({"at": at, "node": node})

func _show_held(id: String) -> void:
	for h in _held:
		h["node"].visible = id in h["at"].get("only", [id])

static func _placeholder_box() -> Node3D:
	var root := Node3D.new()
	for b in [[Vector3(0.36, 0.3, 0.46), Vector3.ZERO, Color("8a6238")],      # card
			[Vector3(0.07, 0.304, 0.464), Vector3.ZERO, Color("c2a878")]]:    # tape
		var mat := StandardMaterial3D.new()
		mat.albedo_color = b[2]
		mat.roughness = 0.9
		var bm := BoxMesh.new()
		bm.size = b[0]
		bm.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = b[1]
		root.add_child(mi)
	return root

## -Z is the barrel (look_at convention); grip at the origin.
static func _placeholder_smg() -> Node3D:
	return _gun_of_boxes([[Vector3(0.07, 0.11, 0.36), Vector3(0, 0.03, -0.12)],    # receiver
			[Vector3(0.035, 0.035, 0.18), Vector3(0, 0.05, -0.38)],         # barrel
			[Vector3(0.05, 0.16, 0.06), Vector3(0, -0.07, -0.16)],          # magazine
			[Vector3(0.05, 0.12, 0.05), Vector3(0, -0.05, 0.0)],            # grip
			[Vector3(0.05, 0.07, 0.16), Vector3(0, 0.02, 0.13)]],           # stock
			[Vector3(0.072, 0.015, 0.06), Vector3(0, 0.09, -0.2)])          # indicator

static func _placeholder_pistol() -> Node3D:
	return _gun_of_boxes([[Vector3(0.05, 0.07, 0.26), Vector3(0, 0.05, -0.1)],     # slide
			[Vector3(0.045, 0.13, 0.06), Vector3(0, -0.03, 0.0)]],          # grip
			[Vector3(0.052, 0.015, 0.1), Vector3(0, 0.075, -0.12)])         # indicator

## Dark metal boxes ([size, centre]) and one lit in cyan.
static func _gun_of_boxes(boxes: Array, lit: Array) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2b2d33")
	mat.roughness = 0.6
	mat.metallic = 0.4
	var light := StandardMaterial3D.new()
	light.albedo_color = Color("3fc6d6")
	light.emission_enabled = true
	light.emission = Color("3fc6d6")
	for b in boxes + [lit]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		bm.material = light if b == lit else mat
		mi.mesh = bm
		mi.position = b[1]
		root.add_child(mi)
	return root

func _place_held() -> void:
	for h in _held:
		if h["at"].has("bone"):
			_place_on_bone(h["node"], h["at"])
		else:
			_place_between_hands(h["node"], h["at"])

func _place_between_hands(node: Node3D, at: Dictionary) -> void:
	var hand_r := _skel.find_bone(at.get("bone_r", "RightHand"))
	var hand_l := _skel.find_bone(at.get("bone_l", "LeftHand"))
	if hand_r < 0 or hand_l < 0:
		return
	var g := _skel.global_transform
	var r := g * _skel.get_bone_global_pose(hand_r).origin
	var l := g * _skel.get_bone_global_pose(hand_l).origin
	var dir := (l - r)
	# "level" 0..1 flattens a barrel that the hands would point up or down
	dir.y *= 1.0 - float(at.get("level", 0.0))
	if dir.length() < 0.001:
		return
	var up := Vector3.UP if absf(dir.normalized().dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	var pos := (r + l) / 2.0 if at.get("model", "") == "placeholder_box" else r
	node.global_position = pos
	node.look_at(pos + dir, up)

func _place_on_bone(node: Node3D, at: Dictionary) -> void:
	var bone := _skel.global_transform * _skel.get_bone_global_pose(_skel.find_bone(at["bone"]))
	var b := bone.basis.orthonormalized()
	var turn := b * _frame(at["along"], at["edge_to"]) * _frame(at["tip"], at["edge"]).inverse()
	var size := _metre * float(at.get("scale", 1.0))
	node.global_transform = Transform3D(turn.scaled_local(Vector3.ONE * size),
		bone.origin + b * (_vec(at["at"]) * _metre) - turn * (_vec(at["grip"]) * size))

static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

## Axes with x along `x` and y as close to `y` as it can be.
static func _frame(x: Array, y: Array) -> Basis:
	var vx := _vec(x).normalized()
	var vz := vx.cross(_vec(y)).normalized()
	return Basis(vx, vz.cross(vx), vz)

## Rest-pose bounds of every mesh, in world space.
func _measure() -> Dictionary:
	var box := AABB()
	var first := true
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	assert(not first, "model has no meshes")
	print("sprite_bake: rest bounds ", box)
	return {"ground": box.position.y, "height": box.size.y,
		"pivot": _model.global_position, "box": box}

func _place_camera(m: Dictionary, px: int) -> void:
	var ss: int = cfg["supersample"]
	var elev := deg_to_rad(float(cfg["camera_elevation_deg"]))
	_cam.rotation = Vector3(-elev, 0, 0)
	# Measure the bounds along the camera's up axis, so a tilted camera (which
	# sees the top of a prop too) still maps the drawn height to figure_px.
	var box: AABB = m["box"]
	var up := _cam.basis.y
	var lo := INF
	var hi := -INF
	var low_corner := Vector3.ZERO
	for i in 8:
		var c := box.get_endpoint(i)
		var v := c.dot(up)
		if v < lo:
			lo = v
			low_corner = c
		hi = maxf(hi, v)
	var h_screen := hi - lo
	var pivot_mode: bool = cfg.get("register", "lowest") == "pivot"
	if pivot_mode:
		# Top-down: scale by standing height only, so every facing (and arms
		# out in a rest pose) gets the same scale.
		h_screen = float(m["height"]) * cos(elev)
	var ppm_hi: float = float(cfg["figure_px"]) * ss / h_screen
	_cam.size = px / ppm_hi
	var h: float = m["height"]
	_cam.near = h * 0.05
	_cam.far = h * 20.0
	var pivot: Vector3 = m["pivot"]
	var foot := Vector3(pivot.x, m["ground"], pivot.z)
	_cam.position = foot + _cam.basis.z * h * 6.0
	# Shift along the camera's up axis so the lowest drawn point lands on
	# ground_row's lower edge. Orthographic, so screen offset is linear.
	_cam.force_update_transform()
	if pivot_mode:
		# The feet centre (a point on the yaw axis) lands on ground_row, so
		# the sprite pivot is the same in every facing.
		low_corner = foot
	var sy := _cam.unproject_position(low_corner).y
	var target := float(int(cfg["ground_row"]) + 1) * ss
	_cam.position += _cam.basis.y * ((target - sy) / ppm_hi)
	_cam.force_update_transform()
	print("sprite_bake: %.1f px/m at sprite scale, lowest point at row %.2f (want %d)" % [
		ppm_hi / ss, _cam.unproject_position(low_corner).y / ss, int(cfg["ground_row"]) + 1])

## Turn the model to facing d. Lights and camera stay put, so the light comes
## from the same place in the world whichever way the character faces.
func _face(d: int) -> void:
	_model.rotation.y = deg_to_rad(float(cfg["facing_yaw_deg"])) + TAU * d / float(_dirs)

## `extra` is an entry of an animation's "poses" list: stills composed by hand
## where no clip exists. "upper": {"clip", "t"} takes everything from the spine
## up from another clip, and "bend": {bone: [x, y, z]} turns bones by degrees in
## the figure's own frame (x + leans forward, y + turns to its left).
func _pose(clip: String, t: float, extra := {}) -> void:
	if _ap == null or clip == "":
		return
	var upper := {}
	if extra.has("upper"):
		_ap.play(extra["upper"]["clip"])
		_ap.seek(extra["upper"]["t"], true)
		var spine := _skel.find_bone("Spine")
		for b in _skel.get_bone_count():
			if _below(b, spine):
				upper[b] = _skel.get_bone_pose_rotation(b)
	_ap.play(clip)
	_ap.seek(t, true)
	for b in upper:
		_skel.set_bone_pose_rotation(b, upper[b])
	var bend: Dictionary = extra.get("bend", {})
	for bone in bend:
		var b := _skel.find_bone(bone)
		var turn := Quaternion.from_euler(Vector3(bend[bone][0], bend[bone][1], bend[bone][2]) * (PI / 180.0))
		var parent := _skel.get_bone_global_pose(_skel.get_bone_parent(b)).basis.get_rotation_quaternion() \
			if _skel.get_bone_parent(b) >= 0 else Quaternion.IDENTITY
		_skel.set_bone_pose_rotation(b, parent.inverse() * turn * parent * _skel.get_bone_pose_rotation(b))
	if cfg["lock_root_xz"] and _root_bone >= 0:
		# Walk in place: strip root motion so the pivot never drifts.
		var p := _skel.get_bone_pose_position(_root_bone)
		_skel.set_bone_pose_position(_root_bone, Vector3(_root_rest.x, p.y, _root_rest.z))
	_place_held()

func _below(bone: int, ancestor: int) -> bool:
	while bone >= 0:
		if bone == ancestor:
			return true
		bone = _skel.get_bone_parent(bone)
	return false

func _grab() -> Image:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _swap_to_normals() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(NORMAL_SHADER)
	# Top-down bakes write normals in the 2D game's frame (see the shader).
	mat.set_shader_parameter("topdown", _dirs > 1)
	mat.set_shader_parameter("elev_deg", float(cfg["camera_elevation_deg"]))
	for mi in _all_meshes():
		(mi as MeshInstance3D).material_override = mat
	# Blended normals at silhouettes are meaningless; keep the pass hard-edged.
	_vp.msaa_3d = Viewport.MSAA_DISABLED

## The model's meshes and those of whatever it holds.
func _all_meshes() -> Array[Node]:
	var meshes := _model.find_children("*", "MeshInstance3D", true, false)
	for h in _held:
		meshes += h["node"].find_children("*", "MeshInstance3D", true, false)
	return meshes

# --- output ---------------------------------------------------------------------

## "glow": true adds a sheet of just the model's lit cyan parts, at half size.
func _swap_to_glow() -> void:
	for mi: MeshInstance3D in _all_meshes():
		mi.material_override = null
		var from := mi.get_active_material(0) as BaseMaterial3D
		var mat := ShaderMaterial.new()
		mat.shader = load(GLOW_SHADER)
		mat.set_shader_parameter("tint", from.albedo_color)
		if from.albedo_texture != null:
			mat.set_shader_parameter("albedo", from.albedo_texture)
		mi.material_override = mat

func _write(shots: Array, colour: Array, normal: Array, glow: Array, m: Dictionary) -> void:
	var cell: int = cfg["cell"]
	var ss: int = cfg["supersample"]
	var sm: int = cfg["smooth_scale"]
	var post := SpritePost.new(cfg["palette"])
	var n := shots.size() / _dirs          # frames per facing = sheet columns
	# "sheet_rows": each facing wraps over this many rows, when one would be too wide.
	var wrap := int(cfg.get("sheet_rows", 1))
	var cols := ceili(n / float(wrap))
	var rows := _dirs * wrap
	var sheets := {
		"pixel": Image.create(cell * cols, cell * rows, false, Image.FORMAT_RGBA8),
		"pixel_normal": Image.create(cell * cols, cell * rows, false, Image.FORMAT_RGBA8),
		"smooth": Image.create(cell * sm * cols, cell * sm * rows, false, Image.FORMAT_RGBA8),
		"smooth_normal": Image.create(cell * sm * cols, cell * sm * rows, false, Image.FORMAT_RGBA8),
	}
	# Review variants of the smooth sheet: palette-graded and ungraded colour.
	# Not checked by the test; they exist to compare against the full snap.
	var grades: Array = cfg.get("smooth_variants", [])
	for g in grades:
		sheets["smooth_grade%02d" % int(round(float(g) * 100))] = Image.create(cell * sm * cols, cell * sm * rows, false, Image.FORMAT_RGBA8)
	var half := cell * sm / 2
	if not glow.is_empty():
		sheets["smooth_glow"] = Image.create(half * cols, half * rows, false, Image.FORMAT_RGBA8)
	for k in shots.size():
		var i := (k % n) % cols
		var row := (k / n) * wrap + (k % n) / cols
		var px := post.to_pixel(colour[k], ss, float(cfg["pixel_coverage"]))
		var smo := post.to_smooth(colour[k], ss / sm)
		for g in grades:
			sheets["smooth_grade%02d" % int(round(float(g) * 100))].blit_rect(
				post.to_smooth(colour[k], ss / sm, float(g)),
				Rect2i(0, 0, cell * sm, cell * sm), Vector2i(i * cell * sm, row * cell * sm))
		sheets["pixel"].blit_rect(px, Rect2i(0, 0, cell, cell), Vector2i(i * cell, row * cell))
		sheets["smooth"].blit_rect(smo, Rect2i(0, 0, cell * sm, cell * sm), Vector2i(i * cell * sm, row * cell * sm))
		sheets["pixel_normal"].blit_rect(SpritePost.normals_down(normal[k], px),
			Rect2i(0, 0, cell, cell), Vector2i(i * cell, row * cell))
		sheets["smooth_normal"].blit_rect(SpritePost.normals_down(normal[k], smo),
			Rect2i(0, 0, cell * sm, cell * sm), Vector2i(i * cell * sm, row * cell * sm))
	for k in glow.size():
		glow[k].resize(half, half, Image.INTERPOLATE_TRILINEAR)
		sheets["smooth_glow"].blit_rect(glow[k], Rect2i(0, 0, half, half), Vector2i((k % n) % cols, (k / n) * wrap + (k % n) / cols) * half)
	var out_dir: String = cfg["out_dir"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var files := {}
	for k in sheets:
		var fname: String = "sheet_%s.png" % k
		var err: int = sheets[k].save_png(ProjectSettings.globalize_path(out_dir + fname))
		files[k] = fname
		print("sprite_bake: wrote %s %dx%d err=%d" % [fname, sheets[k].get_width(), sheets[k].get_height(), err])
	var ranges := []
	var at := 0
	if cfg["animations"].is_empty():
		ranges.append({"id": "still", "clip": "", "first": 0, "count": 1})
	for anim in cfg["animations"]:
		var count: int = anim["poses"].size() if anim.has("poses") else int(anim["frames"])
		ranges.append({"id": anim["id"], "clip": anim.get("clip", "composed"), "first": at, "count": count})
		at += count
	var meta := {
		"_doc": "Written by bake/sprite/sprite_bake.gd. Do not edit; re-bake.",
		"model": cfg["model"],
		"config": config_path(),
		"frames": n,
		"columns": cols,
		"sheet_rows": wrap,
		"directions": _dirs,
		"camera_elevation_deg": cfg["camera_elevation_deg"],
		"animations": ranges,
		"files": files,
		"pixel_cell": cell,
		"smooth_cell": cell * sm,
		"pivot": [cell / 2, int(cfg["ground_row"]) + 1],
		"figure_px": cfg["figure_px"],
		"model_height": m["height"],
		"palette": cfg["palette"],
	}
	var f := FileAccess.open(out_dir + "sheet_meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "  ") + "\n")
	f.close()
	print("sprite_bake: done, %d frames" % n)
