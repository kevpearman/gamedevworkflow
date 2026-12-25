class_name RigHeld
extends RefCounted

## What a rigged figure holds, for the sprite bake and for the live 3D player.
##
## A block, "attach" in a bake config, is a held weapon. Placed every frame from the hands: grip at the
## right hand, barrel along right hand -> left hand (a two-handed hold), so it
## follows any retargeted clip without per-bone offsets. "placeholder_box" is
## carried between the hands instead, and "only" lists the animations that hold it.
##
## With "bone" it's fixed to that one bone instead, for blades. "grip" (a point
## in the weapon's own space) sits at "at" (metres, in the bone's space), its
## "tip" direction points along "along", and its "edge" towards "edge_to".
## "hide" shrinks bones away, for a weapon that brings its own hand.
##
## "in_far_hand" puts it at the second of the two bones, for a gun held out on
## one arm: "bone_r" is then that shoulder and "bone_l" the hand.
##
## A list of these holds several things at once, such as a sword and a pistol.
var items: Array[Dictionary] = []      # {"at": its block, "node": Node3D}
var _skel: Skeleton3D
var _metre := 1.0                      # model units per metre

func _init(skel: Skeleton3D, parent: Node, metre: float, blocks: Variant) -> void:
	_skel = skel
	_metre = metre
	if blocks.is_empty():
		return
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
		parent.add_child(node)
		items.append({"at": at, "node": node})

func meshes() -> Array[Node]:
	var out: Array[Node] = []
	for h in items:
		out += h["node"].find_children("*", "MeshInstance3D", true, false)
	return out

## Shows what is held during the animation `id`.
func show(id: String) -> void:
	for h in items:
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

## The barrel's end, in world space, of whichever gun is showing.
func muzzle() -> Vector3:
	for h in items:
		var tip: Vector3 = {"placeholder_smg": Vector3(0, 0.05, -0.47), "placeholder_pistol": Vector3(0, 0.05, -0.23)}.get(h["at"].get("model", ""), Vector3.ZERO)
		if h["node"].visible and tip != Vector3.ZERO:
			return h["node"].global_transform * tip
	return Vector3.INF

## Call after every new pose.
func place() -> void:
	for h in items:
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
	if at.get("in_far_hand", false):
		pos = l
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
