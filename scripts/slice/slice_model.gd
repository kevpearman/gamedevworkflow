class_name SliceModel
extends Sprite2D

## A character drawn from its 3D model every frame, in place of a baked sheet:
## it turns to any angle, and its poses blend instead of stepping.
##
## Three small viewports film one figure from the bake's camera: its colours,
## its normals and its glow. They feed a CanvasTexture, so the room's 2D lights
## fall on it as they do on the sheets. The model, clips and weapons come from
## the same bake configs (bake/sprite/*.json), so there's one list to keep.
##
## The poses are mixed here rather than by an AnimationTree. A blow has to reach
## contact on the frame the game says so, and the chest has to aim exactly where
## the shot goes while the legs run another way.

const SIZE := Vector2i(400, 400)       # 1080p pixels the figure may cover
const FEET := Vector2(200, 300)        # where it stands in that
const DENSITY := 2                     # rendered this much finer than 1080p
const NORMAL_SHADER := "res://shaders/view_normal.gdshader"
const GLOW_SHADER := "res://shaders/glow_mask.gdshader"
const FALL := "fall:"                  # the clips of the fall config carry this prefix

var glow: Sprite2D
var picture: Texture2D                 # its colours, for after-images
var yaw := 0.0                         # the way it faces: an angle on the screen
var legs := 0.0                        # how far the legs turn off that, for running at an angle

var _moves := {}                       # id -> {"clip", "times"}
var _clips := {}                       # clip -> {"anim", "bones", "hips", "length"}
var _model: Node3D
var _skel: Skeleton3D
var _held: RigHeld
var _cam: Camera3D
var _spine := -1
var _hips := -1
var _above: Array[bool] = []           # bone -> is it the spine or above it
var _aim_bones := [-1, -1]
var _sin_elev := 1.0
var _pose: Array[Quaternion] = []      # what was last shown
var _hips_at := Vector3.ZERO
var _from: Array[Quaternion] = []      # the pose being left
var _from_hips := Vector3.ZERO
var _fade := 0.0                       # 1 down to 0 while leaving it
var _fade_time := 0.1
var _shown := ""

func _init(kit: Dictionary) -> void:
	centered = false
	offset = -FEET * DENSITY
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cfg := _read(kit["bake"])
	var main := _viewport(null)
	_light(main)
	_model = (load(cfg["model"]) as PackedScene).instantiate()
	main.add_child(_model)
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if cfg.has("metal"):
			var mat := mi.get_active_material(0).duplicate() as BaseMaterial3D
			mat.metallic *= float(cfg["metal"])
			mi.material_override = mat
	_skel = _model.find_children("*", "Skeleton3D", true, false)[0]
	_hips = _skel.find_bone("Hips")
	_spine = _skel.find_bone("Spine")
	for b in _skel.get_bone_count():
		_above.append(_below(b, _spine))
		_pose.append(_skel.get_bone_rest(b).basis.get_rotation_quaternion())
	_hips_at = _skel.get_bone_rest(_hips).origin
	for i in 2:
		_aim_bones[i] = _skel.find_bone(kit["aim_bones"][i])
	_add_moves(cfg, "")
	_add_moves(_read(kit["fall_bake"]), FALL)

	var box := AABB()
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mi.get_aabb())
	_held = RigHeld.new(_skel, main, box.size.y / 1.8, cfg.get("attach", {}))
	var elev := deg_to_rad(float(cfg["camera_elevation_deg"]))
	_sin_elev = sin(elev)
	var figure := float(cfg["figure_px"]) * 3.0      # the bake's sprite pixels are 3 of ours
	var normals := _viewport(main)
	var lights := _viewport(main)
	_twins(elev)
	for i in 3:
		_camera([main, normals, lights][i], elev, box, figure, 1 << i)

	picture = main.get_texture()
	var ct := CanvasTexture.new()
	ct.diffuse_texture = picture
	ct.normal_texture = normals.get_texture()
	texture = ct
	material = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA    # as a viewport leaves its edges
	glow = Sprite2D.new()
	glow.centered = false
	glow.offset = offset
	glow.texture = lights.get_texture()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.self_modulate = Color(1.8, 1.8, 1.8)
	add_child(glow)

static func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func _below(bone: int, ancestor: int) -> bool:
	while bone >= 0:
		if bone == ancestor:
			return true
		bone = _skel.get_bone_parent(bone)
	return false

# --- the stage -----------------------------------------------------------------

func _viewport(share: SubViewport) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = SIZE * DENSITY
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if share == null:
		vp.world_3d = World3D.new()
		vp.msaa_3d = Viewport.MSAA_4X
	else:
		vp.world_3d = share.world_3d
	add_child(vp)
	return vp

## The bake's lights: a warm key from the front, a cold rim from behind.
func _light(vp: SubViewport) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("2f3044")
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	vp.world_3d.environment = env
	for l in [[Color("f2b866"), 1.2, Vector3(1.0, 1.1, 0.7)], [Color("3fc6d6"), 1.8, Vector3(-0.7, 0.3, -1.0)]]:
		var light := DirectionalLight3D.new()
		light.light_color = l[0]
		light.light_energy = l[1]
		light.basis = Basis.looking_at(-l[2])
		vp.add_child(light)

## Each mesh again on two hidden layers, for the normals and the glow. They
## share the figure's skeleton, so they move with it.
func _twins(elev: float) -> void:
	var normal := ShaderMaterial.new()
	normal.shader = load(NORMAL_SHADER)
	normal.set_shader_parameter("topdown", true)
	normal.set_shader_parameter("elev_deg", rad_to_deg(elev))
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false) + _held.meshes():
		var from := mi.get_active_material(0) as BaseMaterial3D
		var lit := ShaderMaterial.new()
		lit.shader = load(GLOW_SHADER)
		lit.set_shader_parameter("tint", from.albedo_color)
		if from.albedo_texture != null:
			lit.set_shader_parameter("albedo", from.albedo_texture)
		for i in 2:
			var twin := MeshInstance3D.new()
			twin.mesh = mi.mesh
			twin.skin = mi.skin
			twin.transform = mi.transform
			twin.material_override = normal if i == 0 else lit
			twin.layers = 2 << i
			mi.add_sibling(twin)
			twin.skeleton = mi.skeleton

func _camera(vp: SubViewport, elev: float, box: AABB, figure: float, layer: int) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.cull_mask = layer
	var per_px := box.size.y * cos(elev) / figure
	cam.size = SIZE.y * per_px
	cam.near = box.size.y * 0.05
	cam.far = box.size.y * 20.0
	cam.basis = Basis.from_euler(Vector3(-elev, 0, 0))
	# the feet land on FEET
	cam.position = cam.basis.z * box.size.y * 6.0 + cam.basis.y * (FEET.y - SIZE.y / 2.0) * per_px
	vp.add_child(cam)
	cam.current = true
	if _cam == null:
		_cam = cam

# --- moves and clips -------------------------------------------------------------

func _add_moves(cfg: Dictionary, prefix: String) -> void:
	for a: Dictionary in cfg["animations"]:
		var move := {"clip": prefix, "times": []}
		if a.has("poses"):
			move["clip"] += String(a["poses"][0]["clip"])
			for p in a["poses"]:
				move["times"].append(float(p["t"]))
		else:
			move["clip"] += String(a["clip"])
		_moves[String(a["id"])] = move
	for id in cfg["extra_clips"]:
		_clips[prefix + id] = _clip(cfg["extra_clips"][id])

func _clip(path: String) -> Dictionary:
	var src := (load(path.get_slice("#", 0)) as PackedScene).instantiate()
	var ap: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	var which: String = path.get_slice("#", 1) if "#" in path else ap.get_animation_list()[0]
	var anim: Animation = ap.get_animation(which).duplicate()
	src.free()
	anim.loop_mode = Animation.LOOP_LINEAR
	var bones := {}
	var hips := -1
	for i in anim.get_track_count():
		var b := _skel.find_bone(anim.track_get_path(i).get_concatenated_subnames())
		if b < 0:
			continue
		if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			bones[b] = i
		elif anim.track_get_type(i) == Animation.TYPE_POSITION_3D and b == _hips:
			hips = i
	return {"anim": anim, "bones": bones, "hips": hips, "length": anim.length}

func has_move(id: String) -> bool:
	return _moves.has(id)

## Length in seconds of a looping move's clip.
func length(id: String) -> float:
	return _clips[_moves[id]["clip"]]["length"]

## When in the clip a move is, `part` (0 to 1) of the way through the poses the
## bake picked for it. `keys` says at which parts each of those poses is due.
func moment(id: String, part: float, keys := []) -> float:
	var times: Array = _moves[id]["times"]
	var last := times.size() - 1
	for i in last:
		var a: float = keys[i] if not keys.is_empty() else float(i) / last
		var b: float = keys[i + 1] if not keys.is_empty() else float(i + 1) / last
		if part <= b:
			return lerpf(times[i], times[i + 1], clampf((part - a) / maxf(b - a, 0.0001), 0.0, 1.0))
	return times[last]

## When in the firing move the arms are, `part` of the way from one shot to the next.
func fire_time(part: float) -> float:
	var move: Dictionary = _moves["fire"]
	return moment("fire", part) if not move["times"].is_empty() else clampf(part, 0.0, 1.0) * length("fire") * 0.98

# --- posing ----------------------------------------------------------------------

## Shows the move `id` at clip time `t`. A change of move fades over `fade`
## seconds. `upper` lays the arms and chest of another move on top, `weight` 0
## to 1. With `aims`, the chest then turns until the weapon points along yaw.
func pose(id: String, t: float, fade: float, delta: float, upper := "", upper_t := 0.0, weight := 0.0, aims := 0.0) -> void:
	if id != _shown:
		_from = _pose.duplicate()
		_from_hips = _hips_at
		_fade = 1.0 if _shown != "" else 0.0
		_fade_time = maxf(fade, 0.001)
		_shown = id
	_fade = maxf(0.0, _fade - delta / _fade_time)
	var clip: Dictionary = _clips[_moves[id]["clip"]]
	var anim: Animation = clip["anim"]
	t = fposmod(t, anim.length) if _moves[id]["times"].is_empty() else t
	for b: int in clip["bones"]:
		_pose[b] = anim.rotation_track_interpolate(clip["bones"][b], t)
	var up := anim.position_track_interpolate(clip["hips"], t).y * _skel.motion_scale if clip["hips"] >= 0 else _hips_at.y
	var rest := _skel.get_bone_rest(_hips).origin
	_hips_at = Vector3(rest.x, up, rest.z)              # in place: the game does the moving
	if weight > 0.0:
		var over: Dictionary = _clips[_moves[upper]["clip"]]
		for b: int in over["bones"]:
			if _above[b]:
				_pose[b] = _pose[b].slerp((over["anim"] as Animation).rotation_track_interpolate(over["bones"][b], upper_t), weight)
	if _fade > 0.0:
		var k := smoothstep(0.0, 1.0, _fade)
		for b in _pose.size():
			_pose[b] = _pose[b].slerp(_from[b], k)
		_hips_at = _hips_at.lerp(_from_hips, k)
	for b in _pose.size():
		_skel.set_bone_pose_rotation(b, _pose[b])
	_skel.set_bone_pose_position(_hips, _hips_at)
	_model.rotation.y = PI / 2.0 - floor_angle(yaw) - legs
	_turn_chest(lerp_angle(legs, _aim_error(), aims) if aims > 0.0 else legs)
	_held.show("fire" if aims > 0.5 else id)
	_held.place()

## The camera looks down at a slant, which flattens angles on the floor. This
## is the turn that makes something look, on the screen, as if it points along `a`.
func floor_angle(a: float) -> float:
	return atan2(sin(a) / _sin_elev, cos(a))

## The end of the barrel as drawn, in 1080p pixels from the feet. With no gun up
## it's the zero vector.
func muzzle() -> Vector2:
	var tip := _held.muzzle()
	return Vector2.ZERO if tip == Vector3.INF else _cam.unproject_position(tip) / DENSITY - FEET

## How far, turning left, the chest must go for the weapon to point along yaw.
func _aim_error() -> float:
	var g := _skel.global_transform
	var to := g * _skel.get_bone_global_pose(_aim_bones[1]).origin - g * _skel.get_bone_global_pose(_aim_bones[0]).origin
	return clampf(wrapf(-floor_angle(yaw) - atan2(-to.z, to.x), -PI, PI), -1.9, 1.9)

## Turns everything from the spine up about the vertical, half at each of two joints.
func _turn_chest(angle: float) -> void:
	if absf(angle) < 0.001:
		return
	var turn := Quaternion(Vector3.UP, angle / 2.0)
	for b: int in [_spine, _skel.find_bone("Chest")]:
		var parent := _skel.get_bone_global_pose(_skel.get_bone_parent(b)).basis.get_rotation_quaternion()
		_skel.set_bone_pose_rotation(b, parent.inverse() * turn * parent * _skel.get_bone_pose_rotation(b))
