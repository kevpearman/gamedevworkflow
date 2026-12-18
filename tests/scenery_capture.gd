extends Node

## Diagnostic frames for the scenery style test (not assertions):
## the west office as blocks, smooth kit and pixel kit, from two spots.
## Output: art/dbg_scenery_<style>_<spot>.png (gitignored).

const SPOTS := {"desk": 200.0, "window": 640.0}

var _main: Node
var _p: Walker

func _ready() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_p = _main.get_node("Player")
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run() -> void:
	await _frames(5)
	_main._load_room("west_office", "from_hall")
	await _frames(5)
	var scenery := _main._room.get_node("Scenery") as Scenery
	for style in ["blocks", "smooth", "pixel"]:
		scenery.style = style
		for spot in SPOTS:
			_p.global_position = Vector2(SPOTS[spot], 300)
			_main.get_node("Camera").global_position = _p.global_position + Vector2(0, -95)
			_main.get_node("Camera").reset_smoothing()
			await _frames(20)
			await RenderingServer.frame_post_draw
			var path := "res://art/dbg_scenery_%s_%s.png" % [style, spot]
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
			print("saved ", path)
	get_tree().quit()
