class_name Plate
extends RefCounted

## Loads a baked plate pair and wires it to a room.
##
## The bake writes bake_meta.json alongside the plates. Everything the runtime
## needs about the projection is read from there rather than restated here --
## the notes list "constants duplicated between level and test" as a recurring
## bug class, and a projection constant copied by hand is exactly that bug
## waiting to happen.

const META_PATH := "res://bake/bake_meta.json"

static func load_meta() -> Dictionary:
	var f := FileAccess.open(META_PATH, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}

## Canvas offset that puts the plate's rendered floor line on the room's
## collision floor line, so collision coordinates never have to move.
static func plate_origin(meta: Dictionary) -> Vector2:
	return Vector2(0.0, float(meta["floor_y"]) - float(meta["floor_row"]))

static func make_material(meta: Dictionary, depth_tex: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/occlude.gdshader")
	m.set_shader_parameter("depth_plate", depth_tex)
	m.set_shader_parameter("plate_origin", plate_origin(meta))
	m.set_shader_parameter("plate_size",
		Vector2(float(meta["room_w"]), float(meta["room_h"])))
	# Depth of the character plane at plate row 0, and its slope per row. Both
	# derived from the same numbers the bake used.
	var sin_t := float(meta["sin_tilt"])
	var cos_t := float(meta["cos_tilt"])
	var znear := float(meta["z_near_enc"])
	var zfar := float(meta["z_far_enc"])
	var cam_py := float(meta["cam_py"])
	var cam_z := float(meta["cam_z"])
	var half := float(meta["room_h"]) * 0.5
	# room y for plate row 0 on the z = 0 plane
	var y0 := (0.0 - half) / cos_t + half
	var d0 := (y0 + cam_py) * sin_t + cam_z * cos_t
	var per_row := (sin_t / cos_t) / (zfar - znear)
	m.set_shader_parameter("depth_at_row0", (d0 - znear) / (zfar - znear))
	m.set_shader_parameter("depth_per_row", per_row)
	return m
