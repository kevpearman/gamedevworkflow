class_name Room
extends Node2D

## Camera limits for this room, in local pixels.
@export var bounds := Rect2(0, 0, 640, 360)

## When a baked plate exists for this room, the block art is switched off and
## the plate is drawn in its place. Collision, doors and spawns are untouched
## -- they are the room's real content, and the plate is only its skin.
@export var colour_plate: Texture2D
@export var depth_plate: Texture2D

var plate_meta: Dictionary = {}

func _ready() -> void:
	for node in find_children("*", "Area2D", true, false):
		if node is Door or node is Stairs:
			node.add_to_group("interactable")
	if colour_plate != null:
		_apply_plate()

func uses_plate() -> bool:
	return colour_plate != null

func _apply_plate() -> void:
	plate_meta = Plate.load_meta()
	if plate_meta.is_empty():
		push_warning("room has a plate but no bake_meta.json; leaving block art on")
		return

	# The blocks stay: they are the collision. Only their drawn polygons go.
	var hidden := 0
	for b in find_children("*", "Block", true, false):
		var art := b.get_node_or_null(^"Art") as Polygon2D
		if art != null:
			art.visible = false
			hidden += 1

	var origin := Plate.plate_origin(plate_meta)
	var spr := Sprite2D.new()
	spr.name = "Plate"
	spr.texture = colour_plate
	spr.centered = false
	spr.position = origin
	spr.z_index = -100
	spr.z_as_relative = false
	add_child(spr)
	move_child(spr, 0)
	print("room: plate on, %d block polygons hidden, origin %s" % [hidden, origin])

## Material a character standing in this room should wear to be occluded by
## the plate. Returns null when the room has no plate.
func occlusion_material() -> ShaderMaterial:
	if depth_plate == null or plate_meta.is_empty():
		return null
	return Plate.make_material(plate_meta, depth_plate)
