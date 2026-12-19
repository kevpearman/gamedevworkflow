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

func _use_event() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = &"use"
	e.pressed = true
	return e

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

	await reset(Vector2(1300, 430))
	await hold(&"move_right", int(hz))
	check(p.global_position.x < 1400.0, "crates block walking (x=%.0f)" % p.global_position.x)

	await reset(Vector2(300, 560))
	await hold(&"move_up", int(hz * 1.5))
	var head_y := p.global_position.y - 190.0
	check(head_y > 0.0, "back wall keeps his head on screen (head at y=%.0f)" % head_y)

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

	print("-- courier sprite (8 facings)")
	check(p.sprite != null, "player uses the baked courier sprite")
	if p.sprite != null:
		var sf := p.sprite.sprite_frames
		var all := true
		for d in 8:
			all = all and sf.has_animation(StringName("idle_%d" % d)) and sf.has_animation(StringName("walk_%d" % d))
		check(all, "idle and walk exist for all 8 facings")
		check(sf.get_frame_count(&"walk_0") == 12 and sf.get_frame_count(&"idle_0") == 6, "12 walk frames, 6 idle frames")
		check(p.body != null and p.body.texture is CanvasTexture and (p.body.texture as CanvasTexture).normal_texture != null,
			"courier body carries a normal map for 2D lights")
		var tex: Texture2D = sf.get_frame_texture(&"walk_6", 0)
		var img := (tex as AtlasTexture).atlas.get_image().get_region(Rect2i((tex as AtlasTexture).region))
		check(img.get_used_rect().size.y * p.sprite_scale > 170 and img.get_used_rect().size.y * p.sprite_scale < 215,
			"courier draws ~190 px tall at 1080p (%.0f)" % (img.get_used_rect().size.y * p.sprite_scale))
		await reset(Vector2(300, 560))
		p.aim_override = Vector2(0, 1)
		Input.action_press(&"move_right")
		await frames(int(hz * 0.3))
		check(p.sprite.animation == &"walk_0", "walking right while aiming down faces the walk (walk_0, got %s)" % p.sprite.animation)
		p.face_aim(0.3)
		await frames(2)
		check(p.sprite.animation == &"walk_6", "face_aim turns to the aim while walking (walk_6, got %s)" % p.sprite.animation)
		await frames(int(hz * 0.4))
		check(p.sprite.animation == &"walk_0", "after face_aim ends, faces the walk again (%s)" % p.sprite.animation)
		Input.action_release(&"move_right")
		await frames(int(hz * 0.3))
		check(p.sprite.animation == &"idle_6", "standing still plays idle (%s)" % p.sprite.animation)
		await reset(Vector2(300, 400))
		p.aim_override = Vector2(0, 1)
		Input.action_press(&"move_down")
		var seen := {}
		for i in 14:
			await frames(int(hz * 0.05))
			seen[p.body.frame] = true
		Input.action_release(&"move_down")
		check(seen.size() >= 4, "the drawn body steps through walk frames (%d distinct)" % seen.size())
		check(p.body.frame / p.body.hframes == 6 and p.body.frame % p.body.hframes >= 6, "the drawn body shows the south walk row (cell %d)" % p.body.frame)
		p.aim_override = Vector2.RIGHT

	print("-- two rooms (Isaac-style doors)")
	var dock: SliceRoom = main.rooms["dock"]
	var storage: SliceRoom = main.rooms["storage"]
	check(main.room == dock and not dock.locked, "starts in the loading dock, doors open")
	check(storage.origin() == Vector2(1920, 0), "storage bay sits east of the dock in the world")
	check(dock.art and storage.art, "both rooms use their baked art")
	check(storage._shutter_sprites.has("north") and storage._shutter_sprites["north"].visible, "sealed exit shows its shutter sprite")
	check(storage._lights.size() >= 4 and dock._lights.size() >= 2, "rooms have their lamps and screen lights")
	var atm: Array = dock.find_children("*", "SliceAtmosphere", false, false)
	check(atm.size() == 1 and atm[0]._flicker != null, "dock has its atmosphere layer with a flickering lamp")
	check(dock.find_children("*", "CPUParticles2D", true, false).size() >= 3, "dust and steam particles are running")
	check(storage.door_shut("north") and storage.is_sealed("north"), "storage exit is sealed (needs a keycard later)")
	await reset(Vector2(1700, SliceRoom.FLOOR_MID_Y))
	Input.action_press(&"move_right")
	for i in int(hz * 2.0):
		await frames(1)
		if main.transitions > 0:
			break
	Input.action_release(&"move_right")
	await frames(int(hz * (main.SLIDE + 0.15)))
	check(main.room == storage, "walking through the east door enters the storage bay")
	check(main.cam.position.is_equal_approx(storage.origin() + SliceRoom.SIZE / 2.0), "camera slid to the storage bay")
	check(storage.rect().grow(-SliceRoom.WALL).has_point(p.global_position), "player lands inside the new room, clear of the wall")
	check(storage.locked and storage.door_shut("west"), "uncleared combat room locks its doors behind you")
	await hold(&"move_left", int(hz * 1.0))
	check(main.room == storage and p.global_position.x > 1920.0 + SliceRoom.WALL, "locked door blocks the way back (x=%.0f)" % p.global_position.x)
	p.velocity = Vector2.ZERO
	p.global_position = storage.origin() + storage.data.terminal + Vector2(0, 60)
	await frames(2)
	check(main.near_terminal() == storage, "standing at the terminal offers the hack")
	main._unhandled_input(_use_event())     # what pressing E sends
	await frames(2)
	check(storage.cleared and not storage.door_shut("west"), "hacking the terminal opens the doors")
	check(storage.door_shut("north"), "the sealed exit stays shut after the hack")
	await reset(storage.origin() + Vector2(300, SliceRoom.FLOOR_MID_Y))
	Input.action_press(&"move_left")
	for i in int(hz * 2.0):
		await frames(1)
		if main.room == dock:
			break
	Input.action_release(&"move_left")
	await frames(int(hz * (main.SLIDE + 0.15)))
	check(main.room == dock and main.transitions == 2, "walk back west into the dock")
	check(not dock.locked, "entry room never locks")
	await reset(dock.origin() + Vector2(1700, SliceRoom.FLOOR_MID_Y))
	Input.action_press(&"move_right")
	for i in int(hz * 2.0):
		await frames(1)
		if main.room == storage:
			break
	Input.action_release(&"move_right")
	await frames(int(hz * (main.SLIDE + 0.15)))
	check(main.room == storage and not storage.locked, "a cleared room stays open on return")

	print("\n%d/%d checks passed" % [_pass, _pass + _fail])
	get_tree().quit(1 if _fail > 0 else 0)
