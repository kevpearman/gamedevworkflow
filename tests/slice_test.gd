extends Node

## Headless checks for the slice's movement (step 1).
## Run:  ./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/slice_test.tscn

var _pass := 0
var _fail := 0
var main: Node2D
var p: SlicePlayer

func check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
		print("  PASS  ", what)
	else:
		_fail += 1
		print("  FAIL  ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func hold(action: StringName, n: int) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)

func reset(pos: Vector2) -> void:
	for a in [&"move_up", &"move_down", &"move_left", &"move_right", &"dash"]:
		Input.action_release(a)
	await frames(30)                       # let any dash/fall/cooldown finish
	p.velocity = Vector2.ZERO
	p.global_position = pos
	p.last_safe = pos
	await frames(2)

func _ready() -> void:
	main = load("res://scenes/slice/slice.tscn").instantiate()
	add_child(main)
	await frames(3)
	p = main.player
	p.aim_override = Vector2.RIGHT
	var hz := float(Engine.physics_ticks_per_second)

	print("-- display")
	check(ProjectSettings.get_setting("display/window/size/viewport_width") == 1920
		and ProjectSettings.get_setting("display/window/size/viewport_height") == 1080,
		"design resolution is 1920x1080")
	check(ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items",
		"stretch mode is canvas_items (smooth art stays smooth)")

	print("-- walking")
	await reset(Vector2(300, 560))
	var start := p.global_position
	await hold(&"move_right", int(hz))     # one second
	var moved := p.global_position.x - start.x
	check(moved > p.speed * 0.85 and moved <= p.speed * 1.01,
		"walks ~speed px in 1 s (moved %.0f, speed %.0f)" % [moved, p.speed])
	check(absf(p.global_position.y - start.y) < 1.0, "pure right input does not drift vertically")
	await frames(int(hz * 0.2))
	check(p.velocity.length() < 1.0, "friction stops the player within 0.2 s of release")

	await reset(Vector2(300, 400))
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await frames(int(hz * 0.5))
	check(absf(p.velocity.length() - p.speed) < 2.0,
		"diagonal speed is normalised (%.0f)" % p.velocity.length())
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")

	await reset(Vector2(300, 560))
	await hold(&"move_left", int(hz))
	check(p.global_position.x > SliceRoom.WALL, "outer wall stops the player (x=%.0f)" % p.global_position.x)

	await reset(Vector2(1300, 330))
	await hold(&"move_right", int(hz))
	check(p.global_position.x < 1400.0, "crates block walking (x=%.0f)" % p.global_position.x)

	print("-- railing (low barrier)")
	await reset(Vector2(850, 860))
	await hold(&"move_right", int(hz))
	check(p.global_position.x < 970.0, "walking into the railing is blocked (x=%.0f)" % p.global_position.x)
	await reset(Vector2(920, 860))
	p.start_dash(Vector2.RIGHT)
	await frames(int(hz * 0.4))
	check(p.global_position.x > 1010.0, "dash vaults the railing (x=%.0f)" % p.global_position.x)
	check(p.collision_mask & SlicePlayer.LAYER_LOW, "railing collision is back on after the dash")
	check(not p.test_move(p.global_transform, Vector2.ZERO), "player is not left stuck inside the railing")

	print("-- dash")
	await reset(Vector2(300, 560))
	start = p.global_position
	p.start_dash(Vector2.RIGHT)
	await frames(int(hz * p.dash_time) + 2)
	var dash_dist := p.global_position.x - start.x
	check(absf(dash_dist - p.dash_speed * p.dash_time) < 40.0,
		"dash covers ~%.0f px (got %.0f)" % [p.dash_speed * p.dash_time, dash_dist])
	check(not p.can_dash(), "dash is on cooldown straight after")
	await frames(int(hz * p.dash_cooldown) + 2)
	check(p.can_dash(), "dash is ready again after the cooldown")
	await reset(Vector2(300, 560))
	p.aim_override = Vector2.UP
	Input.action_press(&"dash")
	await frames(int(hz * 0.4))
	Input.action_release(&"dash")
	check(p.global_position.y < 400.0, "standing dash goes in the aim direction (y=%.0f)" % p.global_position.y)
	p.aim_override = Vector2.RIGHT

	print("-- pit")
	await reset(Vector2(700, 300))
	var falls := p.falls
	Input.action_press(&"move_right")
	for i in int(hz * 1.5):
		await frames(1)
		if p.state == SlicePlayer.State.FALL:
			break
	Input.action_release(&"move_right")
	await frames(int(hz * (p.fall_time + 0.1)))
	check(p.falls == falls + 1, "walking into the pit makes the player fall")
	check(p.global_position.x < 880.0 and p.state == SlicePlayer.State.FREE,
		"after falling, player respawns on safe floor (x=%.0f)" % p.global_position.x)
	await reset(Vector2(820, 300))
	falls = p.falls
	p.start_dash(Vector2.RIGHT)
	await frames(int(hz * 0.5))
	check(p.falls == falls and p.global_position.x > 1100.0,
		"dash from the edge clears the pit (x=%.0f)" % p.global_position.x)
	await reset(Vector2(700, 300))
	falls = p.falls
	p.start_dash(Vector2.RIGHT)
	await frames(int(hz * (0.3 + p.fall_time)))
	check(p.falls == falls + 1, "dash started too early lands in the pit")

	print("-- aim")
	p.aim_override = Vector2.RIGHT
	await frames(1)
	var e := p.facing8()
	p.aim_override = Vector2.UP
	await frames(1)
	var n := p.facing8()
	p.aim_override = Vector2(-1, 1)
	await frames(1)
	var sw := p.facing8()
	check(e == 0 and n == 2 and sw == 5, "8-way facing: E=0 N=2 SW=5 (got %d %d %d)" % [e, n, sw])

	print("\n%d/%d checks passed" % [_pass, _pass + _fail])
	get_tree().quit(1 if _fail > 0 else 0)
