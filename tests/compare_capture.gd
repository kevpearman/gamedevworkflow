extends Node

## Same room, same camera, plate off then plate on. The room is identical in
## both frames -- only the skin changes -- so this is a fair before/after.

var _main: Node
var _p: Walker
var _room: Node
var _n := 0

func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_p = _main.get_node("Player")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://art/%s.png" % name))
	print("shot ", name)

func _park(x: float) -> void:
	_p.global_position = Vector2(x, 300)
	_p.state = Walker.State.FREE
	var cam := _main.get_node("Camera") as Camera2D
	cam.position_smoothing_enabled = false
	cam.global_position = Vector2(x, 205)

func _set_plate(on: bool) -> void:
	for b in _room.find_children("*", "Block", true, false):
		var a := b.get_node_or_null(^"Art") as Polygon2D
		if a != null:
			a.visible = not on
	var spr := _room.get_node_or_null("Plate")
	if spr != null:
		spr.visible = on
	var body := _p.get_node_or_null(^"Body") as Node2D
	if body != null:
		for c in body.find_children("*", "CanvasItem", true, false):
			(c as CanvasItem).use_parent_material = on

func _process(_d: float) -> void:
	_n += 1
	match _n:
		6:
			_main.call("_load_room", "west_corridor", "from_office")
		12:
			_room = _main.get_node("WestCorridor")
			_park(560.0)
			_set_plate(false)
		26:
			await _shot("20_before_blocks")
		30:
			_set_plate(true)
		44:
			await _shot("21_after_plate")
		48:
			_park(853.0)
		62:
			await _shot("22_edge_closeup")
			get_tree().quit()
