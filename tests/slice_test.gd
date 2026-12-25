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

## Guards stop moving, shooting and blocking.
func _freeze(r: SliceRoom) -> void:
	for e in r.enemies:
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.collision_layer = 0
		e.position = Vector2(-5000, -5000)

func _fresh() -> void:
	main.queue_free()
	await frames(2)
	main = load("res://scenes/slice/slice.tscn").instantiate()
	add_child(main)
	await frames(3)
	p = main.player
	p.aim_override = Vector2.RIGHT

func _enemy_at(pos: Vector2) -> SliceEnemy:
	var e := SliceEnemy.new()
	e.position = pos
	e._shot_in = 999.0          # quiet unless a check wants it to shoot
	main.rooms["dock"].add_child(e)
	await frames(2)
	e._shot_in = 999.0
	return e

func _combat(hz: float) -> void:
	print("-- shooting and the guard")
	await _fresh()
	await reset(Vector2(300, 420))      # in line with a crate, not the door
	var before := get_tree().get_nodes_in_group("bullet").size()
	var b: SliceBullet = p.fire()
	await frames(1)
	check(b != null and get_tree().get_nodes_in_group("bullet").size() == before + 1, "firing spawns a bullet")
	check(p.fire() == null, "the gun has a fire rate (no second shot the same frame)")
	await frames(int(hz * 1.2))
	check(not is_instance_valid(b) or b.hit_what is StaticBody2D, "a wall stops the bullet")

	await reset(Vector2(800, 860))
	b = null
	await frames(int(hz * p.fire_gap) + 1)
	b = p.fire()
	var low_hit: Object = null
	for i in int(hz * 0.5):
		await frames(1)
		if is_instance_valid(b) and b.hit_what != null:
			low_hit = b.hit_what
			break
	check(low_hit is StaticBody2D and low_hit.collision_layer == 8, "low cover (the railing) stops bullets too")

	await reset(Vector2(300, 560))
	var g := await _enemy_at(Vector2(700, 560))
	check(g.hp == g.max_hp and g.alive(), "a guard spawns with %d HP" % g.max_hp)
	check(g.body != null and g.has_clip("strafe_l") and g.body.texture.diffuse_texture.resource_path.contains("guard_topdown"),
		"the guard draws the baked Tripo guard sheet with rifle clips")
	g.face = Vector2.RIGHT
	g.velocity = Vector2(0, 200)
	g._clip_hold = 0.0
	g._animate(0.016)
	check(g._clip == "strafe_r", "moving sideways to its aim plays a strafe clip (%s)" % g._clip)
	g.velocity = Vector2.ZERO
	await frames(int(hz * p.fire_gap) + 1)
	p.fire()
	await frames(int(hz * 0.4))
	check(g.hp == g.max_hp - 1, "a player bullet takes 1 HP off the guard (hp %d)" % g.hp)
	var fired := 0
	for i in int(hz * 3.0):
		await frames(1)
		if not g.alive():
			break
		p.aim_override = g.global_position - p.global_position   # track it as it circles
		if p.fire() != null:
			fired += 1
	check(not g.alive(), "the guard dies after %d more hits" % fired)
	check(g._clip.begins_with("fall_") and g.has_clip(g._clip), "a dead guard plays a fall (%s)" % g._clip)
	await frames(int(hz * 2.6))
	check(not is_instance_valid(g), "the dead guard falls, fades out and is removed")
	p.aim_override = Vector2.RIGHT

	await reset(Vector2(300, 560))
	var shooter := await _enemy_at(Vector2(900, 900))
	var hp0 := p.hp
	SliceBullet.fire(shooter, Vector2(600, 560), Vector2.LEFT, 720.0, "enemy")
	await frames(int(hz * 0.7))
	check(p.hp == hp0 - 1, "an enemy bullet hurts the player (%d -> %d)" % [hp0, p.hp])
	await frames(int(hz * 0.7))      # mercy time runs out
	hp0 = p.hp
	p.start_dash(Vector2.UP)
	var db := SliceBullet.fire(shooter, Vector2(420, 560 - 60), Vector2.LEFT, 1400.0, "enemy")
	await frames(int(hz * 0.3))
	check(p.hp == hp0 and (not is_instance_valid(db) or db.hit_what != p), "dashing ignores bullets (i-frames)")
	shooter.queue_free()

	await reset(Vector2(300, 560))
	g = await _enemy_at(Vector2(800, 560))
	g._shot_in = 0.0
	g.shot_speed = 500.0
	var aimed := false
	for i in int(hz * 2.0):
		await frames(1)
		if g.state == SliceEnemy.State.AIM:
			aimed = true
			break
	check(aimed, "the guard telegraphs its shot (aim laser) before firing")
	await frames(int(hz * (SliceEnemy.AIM_TIME + 0.1)))
	check(g.shots == 1, "then fires")
	g.queue_free()

	print("-- clearing the storage bay")
	var storage: SliceRoom = main.rooms["storage"]
	p.max_hp = 999
	p.hp = 999
	await reset(Vector2(1700, SliceRoom.FLOOR_MID_Y))
	Input.action_press(&"move_right")
	for i in int(hz * 2.0):
		await frames(1)
		if main.transitions > 0:
			break
	Input.action_release(&"move_right")
	await frames(int(hz * 3.0))
	check(storage.locked and storage.enemies_left() == 3, "three guards hold the storage bay")
	var total := 0
	for i in int(hz * 4.0):            # their first shot comes at a random moment
		total = 0
		for e in storage.enemies:
			total += e.shots
		if total > 0:
			break
		await frames(1)
	check(total > 0, "guards shoot at the player")
	var moved := false
	for e in storage.enemies:
		if e.position.distance_to(storage.data.enemies[storage.enemies.find(e)].pos) > 40.0:
			moved = true
	check(moved, "guards move (close in, back off or circle)")
	for e in storage.enemies.slice(0, 2):
		e.hit(99, Vector2.RIGHT)
	await frames(2)
	check(storage.locked and storage.enemies_left() == 1, "doors stay locked while a guard is alive")
	storage.enemies[2].hit(99, Vector2.RIGHT)
	await frames(2)
	check(storage.cleared and not storage.door_shut("west"), "killing every guard clears the room and opens the doors")
	check(storage.door_shut("north"), "the sealed exit stays sealed")

	print("-- death")
	p.max_hp = 5
	p.hp = 1
	p._invuln = 0.0
	p.hit(1, Vector2.LEFT)
	await frames(2)
	check(p.state == SlicePlayer.State.DEAD and main.dead, "losing the last HP destroys the body")
	check(p.clip.begins_with("fall_") and p._clip_first.has(p.clip), "he falls (%s)" % p.clip)
	check(main._banner.text.begins_with("BODY DESTROYED"), "the death banner shows")
	var dpos := p.global_position
	Input.action_press(&"move_left")
	await frames(10)
	Input.action_release(&"move_left")
	check(p.global_position == dpos and p.fire() == null, "a destroyed body can't move or shoot")

## Fires at `target_point` (as the mouse would) and says whether `e` was hit.
func _shoot_at(e: SliceEnemy, target_point: Vector2, hz: float) -> bool:
	var hp := e.hp
	p._fire_left = 0.0
	p.aim_override = p.aim_at(target_point)
	await frames(2)
	p.fire()
	await frames(int(hz * 0.5))
	return e.hp < hp

func _press(action: StringName) -> void:
	Input.action_press(action)
	await frames(1)
	Input.action_release(action)

## The faults from RUN-GAMEPLAY.md section 2, fixed in every preset.
func _faults(hz: float) -> void:
	print("-- faults fixed in every preset")
	SliceFeel.level = 0
	await _fresh()
	p.shot_spread = 0.0
	for spot in [["head", -175.0], ["chest", -95.0], ["boots", 0.0]]:
		await reset(Vector2(300, 560))
		var g := await _enemy_at(Vector2(750, 560))
		g.set_physics_process(false)
		check(await _shoot_at(g, g.global_position + Vector2(0, spot[1]), hz), "sideways shot with the cursor on a guard's %s hits" % spot[0])
		g.queue_free()
	await reset(Vector2(300, 560))
	var near := await _enemy_at(Vector2(368, 560))
	near.set_physics_process(false)
	check(await _shoot_at(near, near.global_position, hz), "a guard touching you can be shot")
	near.queue_free()
	await reset(Vector2(1369, 430))      # shoulder against the crate
	p.aim_override = Vector2.RIGHT
	p._fire_left = 0.0
	var b := p.fire()
	await frames(int(hz * 0.034))
	check(is_instance_valid(b) and b.hit_what is StaticBody2D, "a shot can't pass through a crate you're touching")

	await reset(Vector2(300, 560))
	p._fire_left = 0.0
	var g := await _enemy_at(Vector2(800, 560))
	g.state = SliceEnemy.State.AIM
	g._t = 0.0
	g.hit(1, Vector2.RIGHT)
	check(g.state == SliceEnemy.State.AIM, "one hit doesn't spoil a guard's aim")
	g.hit(1, Vector2.RIGHT)
	await frames(int(hz * SliceEnemy.AIM_TIME) + 2)
	check(g.state == SliceEnemy.State.MOVE and g.shots == 0, "a second hit during the aim cancels the shot")
	g.queue_free()
	var far := await _enemy_at(Vector2(2100, 560))      # sees through the open door
	p.global_position = Vector2(1500, 625)
	far.global_position = Vector2(2000, 625)
	far._t = 99.0
	far._shot_in = 0.0
	far.speed = 0.0
	await frames(int(hz * 1.5))
	check(far._sees and far.shots == 0, "a guard who sees you from off-screen doesn't shoot")
	far.queue_free()

	await reset(Vector2(300, 560))
	p.start_dash(Vector2.RIGHT)
	await frames(int(hz * (p.dash_time + p.dash_cooldown - 0.1)))
	check(not p.can_dash(), "dash still cooling down...")
	await _press(&"dash")
	await frames(int(hz * 0.12))
	check(p.state == SlicePlayer.State.DASH, "...and a press 0.1 s early still dashes")

## What each heavier preset adds.
func _feel(hz: float, preset: int) -> void:
	SliceFeel.level = preset
	print("-- feel: ", SliceFeel.title())
	await _fresh()
	var fx := SliceFx.it
	await reset(Vector2(300, 560))
	await hold(&"move_right", int(hz * 0.067))
	check(p.velocity.length() > p.speed * 0.95, "at full speed within 0.07 s of pressing")
	await frames(int(hz * 0.25))
	check(p.velocity == Vector2.ZERO, "stopped within 0.25 s of letting go")
	await reset(Vector2(700, 300))
	var x := p.global_position.x
	p.start_dash(Vector2.LEFT)
	await frames(int(hz * p.dash_time) + 2)
	check(absf(x - p.global_position.x - p.dash_speed * p.dash_time) < 45.0, "the dash covers the same ground as today")

	await reset(Vector2(300, 860))
	p.aim_override = Vector2.RIGHT
	Input.action_press(&"move_up")
	for i in 20:
		await frames(1)
		p.fire()
	check(absf(p.velocity.length() - p.speed * SliceFeel.v("fire_move")) < 5.0, "firing slows the feet (%.0f of %.0f)" % [p.velocity.length(), p.speed])
	Input.action_release(&"move_up")
	await frames(int(hz * 1.5))
	check(fx._litter.bits.size() > 0, "casings stay on the floor (%d)" % fx._litter.bits.size())
	check(fx.find_children("*", "PointLight2D", false, false).is_empty(), "muzzle lights go out again")

	await reset(Vector2(300, 560))
	var g := await _enemy_at(Vector2(700, 560))
	g._stagger = 0.0
	x = g.global_position.x
	g.hit(1, Vector2.RIGHT)
	await frames(1)
	check(Engine.time_scale == 1.0, "an ordinary hit doesn't stop the game")
	var before := Time.get_ticks_usec()
	g.hit(9, Vector2.RIGHT)
	check(Engine.time_scale < 1.0, "a kill freezes the game")
	check(Time.get_ticks_usec() - before < 30000, "and doesn't stall it (%.1f ms)" % ((Time.get_ticks_usec() - before) / 1000.0))
	Input.parse_input_event(_key_event(KEY_F))        # pressed during the freeze
	await frames(int(hz * 0.1))
	check(p.strikes == 1, "a strike pressed during the freeze isn't lost")
	Input.parse_input_event(_key_event(KEY_F, false))
	await frames(int(hz * 3.0))
	check(Engine.time_scale == 1.0, "and the freeze ends")
	check(is_instance_valid(g) and g._landed and g.global_position.x > x + 60.0, "the body is thrown and stays (%.0f px)" % (g.global_position.x - x))
	check(g.collision_layer == 0, "you can walk over it")

	# in reach of a step, open floor behind him
	await reset(Vector2(300, 600))
	p.aim_override = Vector2.RIGHT
	g = await _enemy_at(Vector2(520, 600))
	x = g.global_position.x
	g.state = SliceEnemy.State.AIM
	g._t = 0.0
	await _press(&"strike")
	await frames(int(hz * 0.16))
	check(g.hp == g.max_hp - int(p.kit["blows"][0]["damage"]), "a strike steps in and lands (hp %d)" % g.hp)
	check(g.state == SliceEnemy.State.MOVE and g.shots == 0, "it spoils his aim")
	await frames(int(hz * 0.4))
	check(g.global_position.x - x > 130.0, "and throws him (%.0f px)" % (g.global_position.x - x))
	check(p.state == SlicePlayer.State.FREE, "the player is free again")
	g.queue_free()

	await reset(Vector2(1240, 430))
	g = await _enemy_at(Vector2(1330, 430))          # back to the crate
	await _press(&"strike")
	await frames(int(hz * 0.4))
	check(g.hp == g.max_hp - int(p.kit["blows"][0]["damage"]) - int(SliceFeel.v("slam_damage")), "thrown into a crate, he's hurt again (hp %d)" % g.hp)
	await _press(&"strike")
	await frames(int(hz * 0.4))
	check(not g.alive(), "a second strike finishes him")

	await reset(Vector2(300, 600))
	await _press(&"strike")
	await frames(2)
	p.start_dash(Vector2.UP)
	check(p.state == SlicePlayer.State.DASH, "a dash cancels a strike")
	await frames(int(hz * 0.5))

func _samurai(hz: float) -> void:
	print("-- the samurai")
	await _fresh()
	await reset(Vector2(300, 600))
	Input.parse_input_event(_key_event(KEY_Q))
	await frames(3)
	Input.parse_input_event(_key_event(KEY_Q, false))
	check(p.kit["name"] == "SAMURAI" and p.body.texture.diffuse_texture.resource_path.contains("samurai_topdown"),
		"the body key changes into the samurai")
	var missing: Array[String] = []
	for blow in p.kit["blows"] + [p.kit["dash_blow"]]:
		if p._clip_count.get(blow["clip"], 0) != 6:
			missing.append(blow["clip"])
	check(missing.is_empty() and p._clip_count.has("parry"), "every blow has its six frames %s" % [missing])

	# the row of three
	var g := await _enemy_at(Vector2(520, 600))
	g.max_hp = 20
	g.hp = 20
	var clips: Array[String] = []
	var took: Array[int] = []
	for i in 4:
		var had := g.hp
		p.aim_override = g.global_position - p.global_position
		await _press(&"strike")
		await frames(4)
		clips.append(p.clip)
		await frames(int(hz * (0.6 if i == 2 else 0.4)))
		took.append(had - g.hp)
	check(clips == (["strike", "strike2", "strike3", "strike"] as Array[String]), "strikes go left, right, finisher, and round again %s" % [clips])
	check(took[2] > took[0] and took[0] == took[1] and took[0] > 0, "the finisher hits hardest %s" % [took])
	g.queue_free()
	await reset(Vector2(300, 600))
	p.aim_override = Vector2.RIGHT
	await _press(&"strike")
	await frames(int(hz * 1.0))
	await _press(&"strike")
	await frames(3)
	check(p.clip == "strike", "after a pause the row starts over")

	# the dash cut
	await reset(Vector2(300, 600))
	g = await _enemy_at(Vector2(450, 600))
	var beyond := await _enemy_at(Vector2(700, 600))
	var aside := await _enemy_at(Vector2(450, 820))
	p.rounds = 0
	p.start_dash(Vector2.RIGHT)
	await frames(3)
	await _press(&"strike")
	await frames(int(hz * p.dash_time) + 6)
	check(p.clip == "draw_cut", "strike in a dash ends it with a cut")
	check(not g.alive() and not beyond.alive() and aside.hp == aside.max_hp, "it cuts everyone he went through or reached, and nobody else")
	check(p._cooldown_left == 0.0, "a kill up close readies the dash")
	check(p.rounds == p.kit["rounds"], "and two kills load six rounds (%d)" % p.rounds)
	for e in [g, beyond, aside]:
		e.queue_free()

	# the pistol
	await reset(Vector2(300, 600))
	var shot := 0
	for i in int(hz * 2.0):
		await frames(1)
		if p.fire() != null:
			shot += 1
	check(shot == 6 and p.rounds == 0, "the pistol holds six and there's no reload (%d)" % shot)

	# cutting bullets
	await reset(Vector2(300, 600))
	g = await _enemy_at(Vector2(900, 600))
	p.aim_override = Vector2.RIGHT
	var hp0 := p.hp
	var b := SliceBullet.fire(g, Vector2(440, 600), Vector2.LEFT, 720.0, "enemy")
	await _press(&"strike")
	await frames(int(hz * 0.5))
	check(p.hp == hp0 and not g.alive(), "a strike just before a shot lands sends it back at the shooter")
	check(not is_instance_valid(b) or b.hit_what == g, "and the same bullet hits him")
	g.queue_free()
	await reset(Vector2(300, 600))
	g = await _enemy_at(Vector2(900, 600))
	await _press(&"strike")
	await frames(int(hz * 0.27))
	SliceBullet.fire(g, Vector2(400, 600), Vector2.LEFT, 1400.0, "enemy")
	await frames(int(hz * 0.3))
	check(p.hp == hp0 - 1, "too early and the shot hits")
	await reset(Vector2(300, 600))
	p._invuln = 0.0
	hp0 = p.hp
	SliceBullet.fire(g, Vector2(180, 600), Vector2.RIGHT, 1400.0, "enemy")
	await _press(&"strike")
	await frames(int(hz * 0.3))
	check(p.hp == hp0 - 1, "a shot from behind can't be cut")
	g.queue_free()

	p._invuln = 0.0
	p.hp = 1
	p.hit(1, Vector2.LEFT)
	check(p.body.texture.diffuse_texture.resource_path.contains("samurai_fall"), "he has his own falls")
	SliceKit.current = 0
	await _fresh()

func _live(hz: float) -> void:
	print("-- the live 3D body")
	SliceKit.current = 0
	SliceKit.live = true
	await _fresh()
	var model := p.body as SliceModel
	check(model != null and p.glow == model.glow, "the player is drawn from the 3D model")
	await reset(Vector2(400, 640))
	# he shoots exactly the way he's turned, however he's running
	var worst := 0.0
	var off := 0.0
	var fired := 0
	for step in 24:
		p.aim_override = Vector2.from_angle(step * 2.4)
		Input.action_press(&"fire")
		Input.action_press(&"move_right" if step % 4 < 2 else &"move_left")
		for i in int(hz * 0.2):
			var before := p.shots
			await frames(1)
			if p.shots > before:
				fired += 1
				worst = maxf(worst, absf(angle_difference(p.look, p.aim.angle())))
		await get_tree().process_frame
		off = maxf(off, absf(model._aim_error()))
		Input.action_release(&"move_right")
		Input.action_release(&"move_left")
	Input.action_release(&"fire")
	check(fired > 20 and worst < SlicePlayer.ON_TARGET, "no shot leaves before he's turned to it (%d shots, worst %.0f degrees)" % [fired, rad_to_deg(worst)])
	check(off < 0.02, "and his gun is on the aim while his legs run (%.1f degrees)" % rad_to_deg(off))
	p.aim_override = Vector2.RIGHT
	await reset(Vector2(300, 600))
	var ticks := 0
	p.aim_override = Vector2.LEFT
	while absf(angle_difference(p.look, PI)) > 0.01 and ticks < 60:
		await frames(1)
		ticks += 1
	check(ticks <= int(hz * 0.2), "he turns right round in %.2f s" % (ticks / hz))
	# QUICK, the preset to try first: nothing slows the controls
	SliceFeel.level = 3
	p.apply_feel()
	await reset(Vector2(300, 640))
	Input.action_press(&"move_right")
	Input.action_press(&"fire")
	await frames(int(hz * 0.3))
	check(absf(p.velocity.length() - p.speed) < 1.0 and p.speed == 560.0, "with QUICK he runs at full speed while firing (%.0f)" % p.velocity.length())
	Input.action_release(&"move_right")
	Input.action_release(&"fire")
	await frames(int(hz * 0.075))
	check(p.velocity == Vector2.ZERO, "and stops dead within 0.075 s")
	SliceFeel.level = 1
	p.apply_feel()
	# a gamepad with the right stick at rest: the shot goes the way he faces
	p.aim_override = Vector2.ZERO
	p.face_aim(0.5)                       # having just fired must not lock him to the old aim
	p._pad = true
	await hold(&"move_down", int(hz * 0.3))
	check(p.aim.dot(Vector2.DOWN) > 0.99, "right stick at rest: he aims the way he runs %s" % p.aim)
	p._pad = false
	p.aim_override = Vector2.RIGHT
	for id in ["idle", "run", "strafer", "strafel", "fire", "hit", "strike", "dash", "rise", "fall_back"]:
		if not model.has_move(id):
			check(false, "the live body has the move " + id)
	SliceKit.current = 1
	p.change_body()
	await frames(2)
	await _press(&"strike")
	await frames(3)
	await get_tree().process_frame
	await get_tree().process_frame
	check(p.body is SliceModel and p.clip == "strike", "the samurai is live too, and strikes")
	await frames(int(hz))
	p.hp = 1
	p._invuln = 0.0
	p.hit(1, Vector2.LEFT)
	await frames(int(hz * 0.5))
	check(p.clip.begins_with("fall_") and p.body is SliceModel, "and falls (%s)" % p.clip)
	SliceKit.current = 0
	SliceKit.live = false
	await _fresh()

func _key_event(code: Key, down := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	return e

func _ready() -> void:
	SliceKit.current = 0
	SliceKit.live = false                 # the sheets first; _live() covers the 3D body
	SliceFeel.level = 0          # these checks were written for "today"; _feel() covers the rest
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

	print("-- player sprite (8 facings, action set)")
	check(p.body != null and p.body.vframes == 8 * int(p._per_facing / p.body.hframes), "player uses the baked sheet, 8 facings")
	var all := true
	for id in ["idle", "run", "strafer", "strafel", "fire", "hit", "strike", "dash", "rise", "start", "skid", "settle"]:
		all = all and p._clip_first.has(id)
	check(all, "every action has frames")
	check(p.glow.visible and p.glow.frame == p.body.frame, "his lights glow, in step with the body")
	check((p.body.texture as CanvasTexture).normal_texture != null, "the body carries a normal map for 2D lights")
	var img := (p.body.texture as CanvasTexture).diffuse_texture.get_image()
	var cell := img.get_width() / p.body.hframes
	var south := 6 * p._per_facing / p.body.hframes * cell      # the row he faces the camera in
	var tall := img.get_region(Rect2i(0, south, cell, cell)).get_used_rect().size.y * p.sprite_scale
	# ~190 px from crown to heel; the aerial and the leading foot add a little
	check(tall > 170 and tall < 225, "he draws about as tall as the guards (%.0f px)" % tall)
	await reset(Vector2(300, 400))
	p.aim_override = Vector2.RIGHT
	Input.action_press(&"move_right")
	await frames(4)
	check(p.clip == "start" and p.velocity.x > 100.0, "he pushes off into the run, already moving (%s, %.0f px/s)" % [p.clip, p.velocity.x])
	await frames(int(hz * 0.2))
	check(p.clip == "run" and p.facing8() == 0, "running where he aims is a plain run (%s_%d)" % [p.clip, p.facing8()])
	p.aim_override = Vector2.DOWN
	await frames(2)
	check(p.clip == "strafel" and p.facing8() == 6, "aiming down while moving right sidesteps to his left (%s_%d)" % [p.clip, p.facing8()])
	Input.action_release(&"move_right")
	await frames(2)
	check(p.clip == "skid", "letting go at a run skids (%s)" % p.clip)
	await frames(int(hz * 0.15))
	check(p.clip == "settle", "his weight settles (%s)" % p.clip)
	await frames(int(hz * 0.3))
	check(p.clip == "idle", "then he stands (%s)" % p.clip)
	p._fire_left = 0.0
	p.fire()
	await frames(2)
	check(p.clip == "fire", "firing plays the fire clip")
	await reset(Vector2(300, 300))
	Input.action_press(&"move_down")
	var seen := {}
	for i in 14:
		await frames(int(hz * 0.05))
		seen[p.body.frame] = true
	Input.action_release(&"move_down")
	check(seen.size() >= 6, "the body steps through the run (%d distinct frames)" % seen.size())
	await reset(Vector2(300, 560))
	p.start_dash(Vector2.RIGHT)
	await frames(2)
	check(p.clip == "dash", "dashing is a dive...")
	await frames(int(hz * p.dash_time))
	check(p.clip == "rise", "...and he rolls back to his feet (%s)" % p.clip)
	p._fire_left = 0.0
	check(p.fire() != null, "he can fire while rising")
	await frames(1)
	check(p.clip != "rise", "and firing cuts the roll short (%s)" % p.clip)
	await reset(Vector2(300, 560))
	p.start_strike()
	var poses := {}
	for i in int(hz * p.kit["blows"][0]["time"]) + 4:
		await frames(1)
		if p.clip == "strike":
			poses[p.body.frame] = true
	check(poses.size() == 6, "a strike shows its six poses in turn (%d)" % poses.size())
	p.aim_override = Vector2.RIGHT

	print("-- falls")
	check(SliceEnemy.fall_clip(Vector2.LEFT, Vector2.RIGHT, false) == "fall_back" \
		and SliceEnemy.fall_face("fall_back", Vector2.RIGHT) == Vector2.LEFT, "hit from the front he goes over backwards, along the blow")
	check(SliceEnemy.fall_clip(Vector2.LEFT, Vector2.RIGHT, true) == "fall_fold", "or folds up")
	check(SliceEnemy.fall_clip(Vector2.RIGHT, Vector2.RIGHT, true) == "fall_forward" \
		and SliceEnemy.fall_face("fall_forward", Vector2.RIGHT) == Vector2.RIGHT, "hit from behind he drops on his face, along the blow")
	var falls_ok := true
	for dir in [SliceEnemy.FALL_DIR, p.kit["fall"]]:
		var fm: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "sheet_meta.json"))
		var ids: Array = fm["animations"].map(func(a: Dictionary) -> String: return a["id"])
		for id in ["fall_back", "fall_fold", "fall_forward"]:
			falls_ok = falls_ok and ids.has(id)
	check(falls_ok, "both fall sheets hold all three deaths")

	print("-- dock worker sheet")
	var dw := SliceEnemy.new()
	dw.position = Vector2(300, 300)
	main.add_child(dw)
	dw._load_sheet("res://art/characters/dock_worker_topdown/")
	var dw_ok := true
	for id in ["idle", "walk", "carry", "tablet", "rummage", "smoke", "wipe", "lean", "startle", "run", "alarm", "hide", "hit"]:
		dw_ok = dw_ok and dw.has_clip(id)
	check(dw_ok, "the dock worker has every work and panic clip")
	dw.face = Vector2.DOWN
	dw._play_once("hit", 9.0)
	dw._animate(0.0)
	check(dw.body.frame == 6 * dw._per_facing + int(dw._clip_first["hit"]) and dw._per_facing > dw.body.hframes,
		"a guard-type figure can use a sheet that wraps over two rows")
	dw.queue_free()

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
	check(storage._guard_textures.size() == 4, "the guards' art is loaded before the fight, not during it")
	check(storage.enemies.size() == 3, "locking the storage bay brings in its 3 guards")
	_freeze(storage)      # the door checks below don't want a gunfight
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

	await _combat(hz)

	await _faults(hz)
	for preset in [1, 2]:
		await _feel(hz, preset)

	SliceFeel.level = 1
	await _samurai(hz)
	await _live(hz)

	print("\n%d/%d checks passed" % [_pass, _pass + _fail])
	get_tree().quit(1 if _fail > 0 else 0)
