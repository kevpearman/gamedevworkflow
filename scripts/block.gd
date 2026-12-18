@tool
class_name Block
extends StaticBody2D

## Everything in a room is one of these: walls, floors, pillars, furniture.
## Geometry is generated from size, so a room file stays a readable list of
## positions instead of a wall of baked polygon coordinates.

@export var size := Vector2(64.0, 16.0):
	set(v):
		size = v
		_rebuild()
@export var color := Color(0.20, 0.21, 0.30):
	set(v):
		color = v
		_rebuild()
@export var solid := true:
	set(v):
		solid = v
		_rebuild()
## Foreground occluders use positive depth, backdrops negative. This single
## number is most of what sells the sense of depth.
@export var depth := 0:
	set(v):
		depth = v
		_rebuild()

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	var art := get_node_or_null(^"Art") as Polygon2D
	var shape_node := get_node_or_null(^"Shape") as CollisionShape2D
	if art == null or shape_node == null:
		return
	var h := size * 0.5
	art.polygon = PackedVector2Array([
		Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	art.color = color
	z_index = depth
	var rect := shape_node.shape as RectangleShape2D
	if rect == null:
		rect = RectangleShape2D.new()
		shape_node.shape = rect
	rect.size = size
	shape_node.disabled = not solid
	collision_layer = 1 if solid else 0
