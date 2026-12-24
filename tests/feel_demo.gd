extends Node

## Plays the same scripted fight in one feel preset, to film or to grab frames.
## Not a test. Needs xvfb-run in the cloud:
##   ... --rendering-driver opengl3 --write-movie out.avi --fixed-fps 30 \
##       res://tests/feel_demo.tscn -- preset=1
## Add "stills" to save art/dbg_feel_<preset>_<moment>.png (gitignored) instead.

var main: Node2D
var p: SlicePlayer
var preset := 1
var stills := false

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func still(moment: String) -> void:
	if not stills:
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png("res://art/dbg_feel_%d_%s.png" % [preset, moment])

func press(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func guard(pos: Vector2) -> SliceEnemy:
	var g := SliceEnemy.new()
	g.position = pos
	main.rooms["storage"].add_child(g)
	g.modulate.a = 1.0
	g._shot_in = 999.0
	g.speed = 0.0
	return g

func shoot(g: SliceEnemy) -> void:
	for i in 90:
		if not g.alive():
			return
		p.aim_override = p.aim_at(g.body_rect().get_center())
		p.fire()
		await frames(1)

func _ready() -> void:
	seed(7)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("preset="):
			preset = int(a.trim_prefix("preset="))
		stills = stills or a == "stills"
	RenderingServer.render_loop_enabled = not stills     # only draw what's saved
	SliceFeel.level = preset
	main = load("res://scenes/slice/slice.tscn").instantiate()
	add_child(main)
	await frames(2)
	p = main.player
	var room: SliceRoom = main.rooms["storage"]
	room.data.enemies = []
	var o := room.origin()
	main.room = room
	main.cam.position = o + SliceRoom.SIZE / 2.0
	p.global_position = o + Vector2(300, 640)
	p.aim_override = Vector2.RIGHT
	var a := guard(Vector2(700, 460))
	var b := guard(Vector2(1000, 420))
	var c := guard(Vector2(860, 900))
	var d := guard(Vector2(1100, 960))
	await frames(50)
	# run, stop, dash
	Input.action_press(&"move_up")
	await frames(16)
	await still("run")
	Input.action_release(&"move_up")
	await frames(25)
	Input.action_press(&"move_down")
	await frames(14)
	Input.action_release(&"move_down")
	await frames(20)
	# shoot two guards
	p.aim_override = p.aim_at(a.body_rect().get_center())
	await frames(6)
	p.fire()
	await still("shot")
	await shoot(a)
	await still("kill")
	await frames(30)
	await shoot(b)
	await frames(45)
	await still("after")
	# into a crate, for the holes and chips
	p.aim_override = Vector2(0.35, -1).normalized()
	for i in 40:
		p.fire()
		await frames(1)
	await still("crate")
	# down to the last two, by hand
	p.aim_override = Vector2.DOWN
	p.global_position = o + Vector2(620, 660)
	p.start_dash(Vector2.DOWN)
	await frames(24)
	p.aim_override = p.aim_at(c.body_rect().get_center())
	await press(&"strike")
	await frames(5)
	await still("strike")
	await frames(8)
	await still("thrown")
	await frames(36)
	for g: SliceEnemy in [c, d]:
		for i in 4:
			if g.alive():
				p.aim_override = p.aim_at(g.body_rect().get_center())
				await press(&"strike")
				await frames(38)
	await frames(50)
	await still("end")
	get_tree().quit()
