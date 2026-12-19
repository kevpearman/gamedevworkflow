extends Node

## Renders frames of the slice for review. Needs a display (xvfb-run).
## Output: art/dbg_slice_*.png (gitignored diagnostic frames).

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://art/dbg_slice_%s.png" % name)
	print("saved ", name)

func _ready() -> void:
	var main: Node2D = load("res://scenes/slice/slice.tscn").instantiate()
	add_child(main)
	for i in 5:
		await get_tree().physics_frame
	var p: SlicePlayer = main.player
	p.global_position = Vector2(760, 420)
	p.aim_override = Vector2(1, -0.3)
	for i in 4:
		await get_tree().physics_frame
	await shot("1_room")
	p.global_position = Vector2(820, 420)
	p.start_dash(Vector2.RIGHT)
	for i in 7:
		await get_tree().physics_frame
	await shot("2_dash_over_pit")
	get_tree().quit()
