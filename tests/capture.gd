extends Node

var _n := 0
var _main: Node
var _p: Walker

func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_p = _main.get_node("Player")

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://%s.png" % name))
	print("saved ", name)

func _act(a: String) -> void:
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = true
	Input.parse_input_event(ev)

func _process(_d: float) -> void:
	_n += 1
	match _n:
		20:
			_p.global_position = Vector2(470, 470)
		40:
			await _shot("01_entrance")
		45:
			# Mid-hall: statue in the foreground, balcony sightline above.
			_p.global_position = Vector2(900, 470)
		70:
			await _shot("02_atrium")
		75:
			# Foot of the collapsed grand staircase.
			_p.global_position = Vector2(1560, 470)
		105:
			await _shot("03_staircase")
		110:
			_p.global_position = Vector2(200, 470)
		125:
			_act("interact")
		148:
			# Mid depth-tween: player turned away, shrinking into the doorway.
			await _shot("04_door_depth")
		230:
			await _shot("05_corridor")
			get_tree().quit()
