extends Node

## Frames that show whether the depth plate actually occludes. The player is
## parked at three x positions: behind a pillar, in the open, and straddling a
## pillar edge. A fourth frame tints the character with the sampled depth so a
## registration error is visible rather than merely suspected.

var _main: Node
var _p: Walker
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
	_p.scale = Vector2.ONE
	var cam := _main.get_node("Camera") as Camera2D
	cam.position_smoothing_enabled = false
	cam.global_position = Vector2(x, 300 - 95)

func _tint(on: bool) -> void:
	var body := _p.get_node_or_null(^"Body") as Node2D
	if body != null and body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("debug_tint", on)

func _process(_d: float) -> void:
	_n += 1
	match _n:
		8:
			_main.call("_load_room", "west_corridor", "from_office")
		20:
			_park(160.0)          # dead behind Pillar0
		34:
			await _shot("10_behind_pillar")
		38:
			_park(300.0)          # open floor between pillars
		52:
			await _shot("11_open_floor")
		56:
			_park(853.0)          # exactly on Pillar2's right edge: half in, half out
		70:
			await _shot("12_pillar_edge")
		74:
			_tint(true)
			_park(640.0)          # open floor, so the tint is actually visible
		88:
			await _shot("13_depth_tint")
			_tint(false)
		92:
			_park(980.0)          # at the bench
		106:
			await _shot("14_bench")
			get_tree().quit()
