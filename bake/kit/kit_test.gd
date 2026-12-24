extends Node

## Look test for kit props: renders the kit rack (empty and dressed) beside
## Tripo props, from the game camera (ortho, 35 degrees down, room-bake light
## rig), at 1440p scale. Output: user://kit_test.png (path printed).
##
## Run:  xvfb-run -a -s "-screen 0 2560x1440x24" ./Godot_v4.7.2-stable_linux.x86_64 \
##           --rendering-driver opengl3 res://bake/kit/kit_test.tscn

const ELEV_DEG := 35.0
const RENDER := Vector2i(2560, 1440)
const VIEW_H_M := 1080.0 / 128.0      # game: 1080 px tall view, 128 px per metre
const H_M := {"drums_bare": 0.86, "box_load": 1.1, "xray_tunnel": 2.0, "crate": 1.1, "crate_stack": 1.8, "drums": 1.0, "forklift": 2.2, "rack": 3.0, "pallet": 0.144, "junk_pile": 0.5}

var _cache := {}
var _vp: SubViewport

func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = RENDER
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a2a30")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a4a4b4")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("d8d4e0")
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	_vp.add_child(sun)
	sun.rotation = Vector3(deg_to_rad(-62), deg_to_rad(-20), 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = VIEW_H_M
	cam.near = 0.1
	cam.far = 200.0
	_vp.add_child(cam)
	cam.current = true
	cam.rotation = Vector3(-deg_to_rad(ELEV_DEG), 0, 0)
	cam.position = Vector3(0, 1.0, 0) + cam.basis.z * 60.0
	# concrete floor
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("55565a")
	fm.roughness = 0.9
	floor.material_override = fm
	_vp.add_child(floor)
	# back wall strip for context
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(40, 3.4, 0.3)
	wall.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("3d4146")
	wall.material_override = wm
	wall.position = Vector3(0, 1.7, -2.2)
	_vp.add_child(wall)

	if OS.get_cmdline_user_args().has("xray"):
		_xray_layout()
	else:
		_rack_layout()
	await get_tree().process_frame
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	var out := ProjectSettings.globalize_path("user://kit_test.png")
	img.save_png(out)
	print("kit_test: ", out)
	get_tree().quit()

## X-ray tunnel check: as generated (left), stretched to 3 m long (middle),
## and end-on (right), with a box load for scale.
func _xray_layout() -> void:
	_put("xray_tunnel", Vector3(-4.6, 0, -0.8), 90.0)
	_put("xray_tunnel", Vector3(-0.6, 0, -0.8), 90.0, 1.0, 1.5)
	_put("pallet", Vector3(-0.6 + 2.3, 0, -0.8), 0.0)
	_put("box_load", Vector3(-0.6 + 2.3, 0.144, -0.8))
	_put("xray_tunnel", Vector3(4.6, 0, -0.8), 0.0, 1.0, 1.5)

func _rack_layout() -> void:
	# left: empty rack
	_put("rack", Vector3(-4.6, 0, -1.3))
	# middle: dressed rack (pallet + load on each level)
	var rx := -1.4
	_put("rack", Vector3(rx, 0, -1.3))
	for lv in [0.14, 1.55]:
		for px in [-0.66, 0.66]:
			_put("pallet", Vector3(rx + px, lv, -1.3), 90.0)
	_put("box_load", Vector3(rx - 0.66, 0.14 + 0.144, -1.3))
	_put("drums_bare", Vector3(rx + 0.66, 0.14 + 0.144, -1.3), 0.0)
	_put("crate_stack", Vector3(rx - 0.66, 1.55 + 0.144, -1.3), 0.0, 0.62)
	_put("crate", Vector3(rx + 0.66, 1.55 + 0.144, -1.3), 0.0, 0.92)
	# a two-bay run turned 90 degrees (Storage aisles run north-south)
	for i in 2:
		var z := -1.0 + i * 2.75
		_put("rack", Vector3(1.6, 0, z), 90.0)
		for pz in [-0.66, 0.66]:
			_put("pallet", Vector3(1.6, 1.55, z + pz), 90.0)
			if i == 0 or pz < 0:
				_put("pallet", Vector3(1.6, 0.14, z + pz), 90.0)
		_put("drums_bare", Vector3(1.6, 1.55 + 0.144, z - 0.66), 90.0)
		_put("box_load", Vector3(1.6, 1.55 + 0.144, z + 0.66), 90.0)
	_put("crate", Vector3(1.6, 0.14 + 0.144, -1.66), 90.0, 0.85)
	_put("junk_pile", Vector3(1.6, 0.14 + 0.144, -0.34), 0.0, 0.8)
	_put("drums_bare", Vector3(1.6, 0.14 + 0.144, 1.09), 90.0)
	# right: Tripo props on the floor for comparison
	_put("crate_stack", Vector3(3.6, 0, -1.0))
	_put("forklift", Vector3(5.6, 0, 0.6), 90.0)
	_put("pallet", Vector3(3.4, 0, 1.6), 15.0)
	_put("box_load", Vector3(3.4, 0.144, 1.6), 15.0)
	_put("drums", Vector3(4.6, 0, -1.2))

func _put(name: String, pos: Vector3, yaw := 0.0, scale_k := 1.0, stretch_z := 1.0) -> void:
	var key := name
	if name == "drums_bare":
		name = "drums"
	if not _cache.has(key):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		doc.append_from_file(ProjectSettings.globalize_path("res://art/props/%s/source/%s.glb" % [name, name]), st)
		var scene: Node3D = doc.generate_scene(st)
		if key == "drums_bare":
			_strip_below(scene, 0.26)   # cut the Tripo pallet off, keep the drums
		var box := AABB()
		var first := true
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		_cache[key] = [scene, box]
	var e: Array = _cache[key]
	var inst: Node3D = (e[0] as Node3D).duplicate()
	var box: AABB = e[1]
	if stretch_z != 1.0:
		_stretch_middle_z(inst, box, stretch_z)
		box = AABB(Vector3(box.position.x, box.position.y, box.get_center().z - box.size.z * stretch_z / 2.0), Vector3(box.size.x, box.size.y, box.size.z * stretch_z))
	var k: float = H_M.get(key, H_M[name]) / box.size.y * scale_k
	inst.scale = Vector3.ONE * k
	inst.rotation_degrees.y = yaw
	var off := inst.basis * (box.get_center() * k)
	inst.position = Vector3(pos.x - off.x, pos.y - box.position.y * k, pos.z - off.z)
	_vp.add_child(inst)

## Drops every triangle lying wholly in the bottom `frac` of the model's
## height (e.g. the pallet baked into Tripo's drums), so it can sit on a
## kit pallet like everything else.
func _strip_below(scene: Node3D, frac: float) -> void:
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = (mi as MeshInstance3D).mesh
		var cut := src.get_aabb().position.y + src.get_aabb().size.y * frac
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var arrays := src.surface_get_arrays(si)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				if maxf(v[idx[t]].y, maxf(v[idx[t + 1]].y, v[idx[t + 2]].y)) > cut:
					keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
			arrays[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(si, src.surface_get_material(si))
		(mi as MeshInstance3D).mesh = out

## Lengthens a model along its local Z by stretching only the middle band,
## so the end frames keep their shape (same idea as room_bake's X stretch).
func _stretch_middle_z(inst: Node3D, box: AABB, f: float) -> void:
	var cz := box.get_center().z
	var half := box.size.z / 2.0
	var keep := half * 0.3
	var inner := half - keep
	var new_inner := half * f - keep
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = (mi as MeshInstance3D).mesh
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var arrays := src.surface_get_arrays(si)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var z := v[i].z - cz
				z = z * new_inner / inner if absf(z) <= inner else signf(z) * (new_inner + absf(z) - inner)
				v[i].z = z + cz
			arrays[Mesh.ARRAY_VERTEX] = v
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(si, src.surface_get_material(si))
		(mi as MeshInstance3D).mesh = out
