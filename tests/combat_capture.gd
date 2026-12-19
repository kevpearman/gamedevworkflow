extends Node

## Renders combat frames in the storage bay for review. Needs xvfb-run.
## Output: art/dbg_combat_*.png (gitignored diagnostic frames).

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://art/dbg_combat_%s.png" % name)
	print("saved ", name)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	var main: Node2D = load("res://scenes/slice/slice.tscn").instantiate()
	add_child(main)
	await frames(5)
	var p: SlicePlayer = main.player
	p.max_hp = 999
	p.hp = 999
	p.global_position = Vector2(1700, SliceRoom.FLOOR_MID_Y)
	Input.action_press(&"move_right")
	for i in 120:
		await frames(1)
		if main.transitions > 0:
			break
	Input.action_release(&"move_right")
	await frames(40)
	var room: SliceRoom = main.room
	p.global_position = room.origin() + Vector2(420, 620)
	# fight for a while, firing at the nearest guard
	var aimed_shot := false
	for i in 150:
		await frames(1)
		var g: SliceEnemy = null
		for e in room.enemies:
			if is_instance_valid(e) and e.alive():
				g = e
				break
		if g == null:
			break
		p.aim_override = g.global_position - p.global_position
		p.fire()
		if i > 70 and not aimed_shot:
			for e in room.enemies:
				if is_instance_valid(e) and e.state == SliceEnemy.State.AIM and e._t > 0.25:
					aimed_shot = true
		if aimed_shot or i == 149:
			break
	await shot("1_firefight")
	await frames(6)
	await shot("2_firefight_b")
	for e in room.enemies:
		if is_instance_valid(e) and e.alive():
			e.hit(99, Vector2.RIGHT)
	await frames(50)
	await shot("3_cleared")
	get_tree().quit()
