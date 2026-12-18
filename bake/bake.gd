extends Node

## Renders the corridor twice from one camera: a lit colour plate, then a depth
## plate with every material swapped for the depth encoder. Same scene, same
## camera, same frame size -- so the two plates are registered by construction.
##
## The render goes through a SubViewport sized exactly to the room, not the
## root viewport, because the project's stretch settings own the root and would
## silently resize the plate.

const ROOM_W := 1400
const ROOM_H := 400
const OUT_DIR := "res://art/"

var _vp: SubViewport
var _scene: Node3D
var _phase := 0
var _frames := 0

func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(ROOM_W, ROOM_H)
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	_scene = load("res://bake/corridor_3d.tscn").instantiate()
	_vp.add_child(_scene)
	_apply_camera()
	print("bake: scene loaded into subviewport ", _vp.size)

## The camera is set here rather than trusted from the .tscn, because a
## hand-written Transform3D basis is easy to get transposed. Setting position
## and rotation explicitly is unambiguous; the resulting transform is printed
## so it can be written back into the generator.
func _apply_camera() -> void:
	var f := FileAccess.open("res://bake/bake_meta.json", FileAccess.READ)
	var meta: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	var cam := _scene.get_node("Camera") as Camera3D
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = float(meta["ortho_size"])
	cam.position = Vector3(meta["cam_px"], meta["cam_py"], meta["cam_z"])
	cam.rotation = Vector3(-deg_to_rad(float(meta["tilt_deg"])), 0.0, 0.0)
	cam.near = 1.0
	cam.far = 1400.0
	cam.current = true
	print("bake: camera basis ", cam.transform.basis)
	print("bake: camera origin ", cam.transform.origin, " size ", cam.size)
	# Probe the projection empirically: where do known room points land?
	for probe in [[0.0, 0.0], [200.0, 0.0], [400.0, 0.0], [300.0, -90.0], [300.0, 160.0]]:
		var wp := Vector3(700.0, -probe[0], probe[1])
		var sp := cam.unproject_position(wp)
		print("bake: room y=%.0f z=%.0f -> plate row %.2f" % [probe[0], probe[1], sp.y])

func _swap_to_depth() -> void:
	var f := FileAccess.open("res://bake/bake_meta.json", FileAccess.READ)
	var meta: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	var znear := float(meta["z_near_enc"])
	var zfar := float(meta["z_far_enc"])
	var sh := load("res://shaders/depth_encode.gdshader")
	var n := 0
	for m in _scene.find_children("*", "MeshInstance3D", true, false):
		var sm := ShaderMaterial.new()
		sm.shader = sh
		# These MUST be set. Leaving them at the shader's declared defaults
		# silently clamps most of the room to "infinitely far" and produces a
		# plate that looks empty but renders without error.
		sm.set_shader_parameter("z_near_enc", znear)
		sm.set_shader_parameter("z_far_enc", zfar)
		(m as MeshInstance3D).material_override = sm
		n += 1
	print("bake: depth window %.1f .. %.1f" % [znear, zfar])
	for l in _scene.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false
	var we := _scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null:
		var e := we.environment
		e.ambient_light_energy = 0.0
		e.background_color = Color(1, 1, 1)   # empty space reads as maximally far
		e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		e.tonemap_exposure = 1.0
	# Antialiasing would blend depth values across silhouettes and invent
	# surfaces that are not there. The depth plate must be hard-edged.
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	print("bake: swapped ", n, " materials to depth encoder, MSAA off")

func _save(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	var path := ProjectSettings.globalize_path(OUT_DIR + fname)
	var err := img.save_png(path)
	print("bake: wrote %s  %dx%d  err=%d" % [fname, img.get_width(), img.get_height(), err])

func _process(_d: float) -> void:
	_frames += 1
	if _phase == 0 and _frames > 12:
		_phase = 1
		await _save("corridor_colour.png")
	elif _phase == 1:
		_phase = 2
		_swap_to_depth()
		_frames = 0
	elif _phase == 2 and _frames > 8:
		_phase = 3
		await _save("corridor_depth.png")
		get_tree().quit()
