extends Node

## Runs, turns and shoots as the work-frame, to film or to grab stills. Not a
## test. Run it like feel_demo.gd. After "--": "sprites" draws the baked sheets
## instead of the live model, "samurai" plays the other body, and "stills"
## saves art/dbg_live_*.png (gitignored) every few frames.

var main: Node2D
var p: SlicePlayer
var stills := false
var shots := 0

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		if stills and i % 6 == 5:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			var img := get_viewport().get_texture().get_image()
			var at := Vector2i(p.get_global_transform_with_canvas().origin * (float(img.get_width()) / 1920.0))
			img.get_region(Rect2i(at - Vector2i(220, 260), Vector2i(440, 360))).save_png("res://art/dbg_live_%03d.png" % shots)
			shots += 1

## Runs along `way` for `n` sixtieths of a second, shooting at `at` (room position) if it's given.
func run(way: Vector2, n: int, at := Vector2.ZERO) -> void:
	n *= Engine.physics_ticks_per_second / 60
	for a in [[&"move_left", way.x < -0.3], [&"move_right", way.x > 0.3], [&"move_up", way.y < -0.3], [&"move_down", way.y > 0.3]]:
		if a[1]:
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])
	if at != Vector2.ZERO:
		Input.action_press(&"fire")
	for i in n:
		if at != Vector2.ZERO:
			main.get_viewport().warp_mouse((main.room.origin() + at + Vector2(0, -90)) - main.cam.position + SliceRoom.SIZE / 2.0)
			p.aim_override = main.room.origin() + at - p.global_position
		elif way != Vector2.ZERO:
			p.aim_override = way
		await frames(1) if not stills else await frames_one(i)
	Input.action_release(&"fire")

func frames_one(i: int) -> void:
	await get_tree().physics_frame
	if i % 8 == 7:
		await frames(6)

func _ready() -> void:
	seed(7)
	var args := OS.get_cmdline_user_args()
	SliceKit.live = not "sprites" in args
	SliceKit.current = 1 if "samurai" in args else 0
	stills = "stills" in args
	main = load("res://scenes/slice/slice.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	RenderingServer.render_loop_enabled = not stills
	p = main.player
	var room: SliceRoom = main.rooms["storage"]
	room.data.enemies = []
	main.room = room
	main.cam.position = room.origin() + SliceRoom.SIZE / 2.0
	p.global_position = room.origin() + Vector2(620, 880)
	p.reset_physics_interpolation()
	var target := Vector2(1000, 520)
	for at in [Vector2(1000, 520), Vector2(1240, 860)]:
		var g := SliceEnemy.new()
		g.position = at
		g.max_hp = 9
		g._shot_in = 999.0
		g.speed = 0.0
		room.add_child(g)
		g.modulate.a = 1.0
	await get_tree().physics_frame
	await run(Vector2.ZERO, 20, target)
	await run(Vector2(1, 0), 44, target)
	await run(Vector2(-1, 0), 40, target)
	await run(Vector2(-1, -1), 24)
	await run(Vector2(1, 0), 24)
	await run(Vector2(1, 1), 20, target)
	await run(Vector2(0, 1), 16, target)
	p.start_dash(Vector2.RIGHT)
	await run(Vector2(1, 0), 30)
	await run(Vector2.ZERO, 30)
	get_tree().quit()
