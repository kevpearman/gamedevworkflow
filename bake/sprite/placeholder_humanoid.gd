class_name PlaceholderHumanoid
extends RefCounted

## A stand-in for the Meshy courier, built entirely in code so the bake harness
## can be proven with no external model.
##
## It has the same shape the harness expects from an imported GLB/FBX:
##   root Node3D
##     Skeleton3D        bones named after SkeletonProfileHumanoid
##       BoneAttachment3D + MeshInstance3D per body part (rigid, not skinned)
##     AnimationPlayer   clips "idle" and "walk" on bone rotation tracks
##
## Bone names follow Godot's humanoid profile (Hips, Spine, Chest, LeftUpperLeg
## ...), which is what a GLB imported with a BoneMap + SkeletonProfileHumanoid
## also ends up with. Every rest rotation is identity and the figure faces +Z
## (glTF forward), so a clip's keys are plain local rotations.
##
## Units are metres; the harness scales by the measured height, so the model's
## absolute size never matters.

# Colours are palette entries (art/palette.hex) pushed slightly brighter, because
# the bake lights them and then snaps back to the palette.
const COAT := Color("3a3c55")
const COAT_DARK := Color("2a2b40")
const TROUSERS := Color("34364c")
const BOOTS := Color("4a3a2e")
const SKIN := Color("b08458")
const PACK := Color("55586f")
const GUN := Color("2a2b38")
const VISOR := Color("3fc6d6")

const HIP_Y := 1.0
const THIGH := 0.44
const SHIN := 0.44
const UPPER_ARM := 0.29
const FOREARM := 0.26

## Bone table: name, parent, rest offset from parent (metres).
const BONES := [
	["Hips", "", Vector3(0, HIP_Y, 0)],
	["Spine", "Hips", Vector3(0, 0.10, 0)],
	["Chest", "Spine", Vector3(0, 0.17, 0)],
	["Neck", "Chest", Vector3(0, 0.26, 0)],
	["Head", "Neck", Vector3(0, 0.08, 0)],
	["LeftUpperArm", "Chest", Vector3(0.21, 0.22, 0)],
	["LeftLowerArm", "LeftUpperArm", Vector3(0, -UPPER_ARM, 0)],
	["LeftHand", "LeftLowerArm", Vector3(0, -FOREARM, 0)],
	["RightUpperArm", "Chest", Vector3(-0.21, 0.22, 0)],
	["RightLowerArm", "RightUpperArm", Vector3(0, -UPPER_ARM, 0)],
	["RightHand", "RightLowerArm", Vector3(0, -FOREARM, 0)],
	["LeftUpperLeg", "Hips", Vector3(0.10, -0.04, 0)],
	["LeftLowerLeg", "LeftUpperLeg", Vector3(0, -THIGH, 0)],
	["LeftFoot", "LeftLowerLeg", Vector3(0, -SHIN, 0)],
	["RightUpperLeg", "Hips", Vector3(-0.10, -0.04, 0)],
	["RightLowerLeg", "RightUpperLeg", Vector3(0, -THIGH, 0)],
	["RightFoot", "RightLowerLeg", Vector3(0, -SHIN, 0)],
]

static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "PlaceholderHumanoid"
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	root.add_child(skel)
	for b in BONES:
		var i := skel.add_bone(b[0])
		if b[1] != "":
			skel.set_bone_parent(i, skel.find_bone(b[1]))
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, b[2]))
	skel.reset_bone_poses()
	_dress(skel)
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _idle())
	lib.add_animation("walk", _walk())
	ap.add_animation_library("", lib)
	return root

# --- body ---------------------------------------------------------------------

static func _dress(skel: Skeleton3D) -> void:
	# Torso: a tapered coat from hips to shoulders, plus a short skirt so the
	# coat silhouette reads at 46 px.
	_part(skel, "Spine", _cyl(0.17, 0.19, 0.42), COAT, Vector3(0, 0.17, 0))
	_part(skel, "Hips", _cyl(0.19, 0.24, 0.36), COAT_DARK, Vector3(0, -0.14, 0.0))
	_part(skel, "Chest", _box(Vector3(0.30, 0.38, 0.22)), PACK, Vector3(0, 0.06, -0.19))
	# Head: hood shell with the face set forward and a cyan visor strip.
	_part(skel, "Neck", _cyl(0.06, 0.07, 0.1), SKIN, Vector3(0, 0.03, 0))
	_part(skel, "Head", _sphere(0.135), COAT, Vector3(0, 0.12, -0.02))
	_part(skel, "Head", _sphere(0.10), SKIN, Vector3(0, 0.10, 0.06))
	_part(skel, "Head", _box(Vector3(0.16, 0.035, 0.05)), VISOR, Vector3(0, 0.13, 0.145), true)
	for side in ["Left", "Right"]:
		_part(skel, side + "UpperArm", _cap(0.06, UPPER_ARM + 0.08), COAT, Vector3(0, -UPPER_ARM * 0.5, 0))
		_part(skel, side + "LowerArm", _cap(0.05, FOREARM + 0.06), COAT, Vector3(0, -FOREARM * 0.5, 0))
		_part(skel, side + "Hand", _sphere(0.045), SKIN, Vector3(0, -0.04, 0))
		_part(skel, side + "UpperLeg", _cap(0.075, THIGH + 0.1), TROUSERS, Vector3(0, -THIGH * 0.5, 0))
		_part(skel, side + "LowerLeg", _cap(0.06, SHIN + 0.06), TROUSERS, Vector3(0, -SHIN * 0.5, 0))
		_part(skel, side + "Foot", _box(Vector3(0.10, 0.09, 0.24)), BOOTS, Vector3(0, -0.035, 0.05))
	# Pistol in the right hand, barrel forward.
	_part(skel, "RightHand", _box(Vector3(0.04, 0.10, 0.06)), GUN, Vector3(0, -0.07, 0.0))
	_part(skel, "RightHand", _box(Vector3(0.04, 0.05, 0.19)), GUN, Vector3(0, -0.03, 0.08))

static func _part(skel: Skeleton3D, bone: String, mesh: Mesh, col: Color, offset: Vector3, emissive := false) -> void:
	var att := BoneAttachment3D.new()
	att.name = "Att_%s_%d" % [bone, skel.get_child_count()]
	att.bone_name = bone
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if emissive:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	att.add_child(mi)

static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 16
	return m

static func _cap(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return m

static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m

static func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m

# --- clips --------------------------------------------------------------------
# Angles in degrees about the bone's local X axis. With the figure facing +Z,
# a negative X rotation swings a downward-pointing limb forward.

const KEYS := 24

static func _walk() -> Animation:
	var a := Animation.new()
	a.length = 1.0
	a.loop_mode = Animation.LOOP_LINEAR
	var tr := {}
	for b in ["Hips", "Spine", "Head", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
			"RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperArm",
			"LeftLowerArm", "RightUpperArm", "RightLowerArm"]:
		tr[b] = _rot_track(a, b)
	var hip_pos := _pos_track(a, "Hips")
	for k in KEYS + 1:
		var p := float(k) / KEYS
		var t := p * a.length
		for side in [["Left", 0.0], ["Right", 0.5]]:
			var q: float = fmod(p + side[1], 1.0)
			var thigh := -26.0 * sin(TAU * q)
			var knee := 6.0 + 48.0 * pow(maxf(0.0, cos(TAU * q)), 1.5)
			var foot := -(thigh + knee) * 0.85
			_rk(a, tr[side[0] + "UpperLeg"], t, thigh)
			_rk(a, tr[side[0] + "LowerLeg"], t, knee)
			_rk(a, tr[side[0] + "Foot"], t, foot)
			# Arms swing against the legs on the same side.
			var arm := 18.0 * sin(TAU * q)
			if side[0] == "Right":
				arm = arm * 0.5 - 8.0  # gun hand: tighter swing
			_rk(a, tr[side[0] + "UpperArm"], t, arm)
			_rk(a, tr[side[0] + "LowerArm"], t, -18.0 - 8.0 * maxf(0.0, -sin(TAU * q)))
		_rk(a, tr["Spine"], t, 6.0)
		_rk(a, tr["Head"], t, -4.0)
		a.rotation_track_insert_key(tr["Hips"], t,
			Quaternion.from_euler(Vector3(0, deg_to_rad(5.0 * sin(TAU * p)), 0)))
		a.position_track_insert_key(hip_pos, t, Vector3(0, HIP_Y - 0.035 + 0.025 * cos(2.0 * TAU * p), 0))
	return a

static func _idle() -> Animation:
	var a := Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	var tr := {}
	for b in ["Spine", "Head", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg",
			"RightLowerLeg", "LeftFoot", "RightFoot", "LeftUpperArm", "RightUpperArm",
			"LeftLowerArm", "RightLowerArm"]:
		tr[b] = _rot_track(a, b)
	var hip_pos := _pos_track(a, "Hips")
	for k in KEYS + 1:
		var p := float(k) / KEYS
		var t := p * a.length
		var br := sin(TAU * p)
		_rk(a, tr["Spine"], t, 2.0 + 1.5 * br)
		_rk(a, tr["Head"], t, -1.0 - 1.0 * br)
		# Weight a little back on the rear leg, front leg slightly forward.
		_rk(a, tr["LeftUpperLeg"], t, -8.0)
		_rk(a, tr["LeftLowerLeg"], t, 6.0)
		_rk(a, tr["LeftFoot"], t, 2.0)
		_rk(a, tr["RightUpperLeg"], t, 7.0)
		_rk(a, tr["RightLowerLeg"], t, 3.0)
		_rk(a, tr["RightFoot"], t, -10.0)
		_rk(a, tr["LeftUpperArm"], t, 4.0 + 2.0 * br)
		_rk(a, tr["LeftLowerArm"], t, -12.0)
		_rk(a, tr["RightUpperArm"], t, -10.0)
		_rk(a, tr["RightLowerArm"], t, -30.0 - 3.0 * br)
		a.position_track_insert_key(hip_pos, t, Vector3(0, HIP_Y - 0.012 - 0.006 * br, 0))
	return a

static func _rot_track(a: Animation, bone: String) -> int:
	var i := a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(i, NodePath("Skeleton3D:" + bone))
	return i

static func _pos_track(a: Animation, bone: String) -> int:
	var i := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(i, NodePath("Skeleton3D:" + bone))
	return i

static func _rk(a: Animation, track: int, t: float, deg: float) -> void:
	a.rotation_track_insert_key(track, t, Quaternion.from_euler(Vector3(deg_to_rad(deg), 0, 0)))
