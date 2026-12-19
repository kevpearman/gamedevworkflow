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
	p.global_position = Vector2(760, 480)
	p.aim_override = Vector2(1, 0.6)
	for i in 4:
		await get_tree().physics_frame
	await shot("1_room")
	p.global_position = Vector2(820, 480)
	p.start_dash(Vector2.RIGHT)
	for i in 7:
		await get_tree().physics_frame
	await shot("2_dash_over_pit")
	# Through the east door into the storage bay: doors lock behind you.
	p.global_position = Vector2(1700, SliceRoom.FLOOR_MID_Y)
	p.aim_override = Vector2.RIGHT
	Input.action_press(&"move_right")
	for i in 120:
		await get_tree().physics_frame
		if main.transitions > 0:
			break
	Input.action_release(&"move_right")
	for i in 10:
		await get_tree().physics_frame
	await shot("3_mid_slide")
	for i in 30:
		await get_tree().physics_frame
	p.global_position = main.room.origin() + main.room.data.terminal + Vector2(-60, 80)
	p.aim_override = Vector2(0.5, -1)
	for i in 4:
		await get_tree().physics_frame
	await shot("4_storage_locked")
	main.room.unlock()
	for i in 4:
		await get_tree().physics_frame
	await shot("5_storage_hacked")
	get_tree().quit()
