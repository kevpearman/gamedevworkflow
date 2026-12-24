extends Node

## Headless checks for the Freight Receiving greybox floor.
## Run:  ./Godot_v4.7.2-stable_linux.x86_64 --headless res://tests/greybox_test.tscn

var _pass := 0
var _fail := 0
var main: Node2D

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

func _load(entry: String) -> void:
	if main:
		main.queue_free()
		await frames(2)
	var script: GDScript = load("res://scripts/greybox/gb_main.gd")
	script.set("entry", entry)
	main = load("res://scenes/greybox/freight_floor.tscn").instantiate()
	add_child(main)
	await frames(3)

func _freeze_all() -> void:
	for g in get_tree().get_nodes_in_group("enemy"):
		g.process_mode = Node.PROCESS_MODE_DISABLED
		g.collision_layer = 0
		g.position = Vector2(-50000, -50000)

func _ready() -> void:
	print("greybox_test")
	await _load("lorry")
	var plan := GbFloor.rooms()
	check(main.rooms.size() == 8, "8 rooms built (4 main, cage, 3 exits)")
	# Rooms must not overlap.
	var overlap := false
	var ids: Array = main.rooms.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if main.rooms[ids[i]].rect().intersects(main.rooms[ids[j]].rect()):
				overlap = true
				print("    overlap: ", ids[i], " ", ids[j])
	check(not overlap, "rooms don't overlap")
	# Every link gives both rooms a door, inside the floor area.
	var bad := 0
	for l in GbFloor.LINKS:
		var a: GbRoom = main.rooms[l.a]
		var b: GbRoom = main.rooms[l.b]
		var da: Array = a.doors.filter(func(d: Dictionary) -> bool: return d.to == l.b)
		var db: Array = b.doors.filter(func(d: Dictionary) -> bool: return d.to == l.a)
		if da.size() != 1 or db.size() != 1:
			bad += 1
			continue
		for pair in [[a, da[0]], [b, db[0]]]:
			var r: GbRoom = pair[0]
			var d: Dictionary = pair[1]
			var horiz: bool = d.side == "north" or d.side == "south"
			var lim := r.inner()
			var lo := lim.position.x if horiz else lim.position.y
			var hi := lim.end.x if horiz else lim.end.y
			if d.a < lo or d.b > hi:
				bad += 1
				print("    door outside floor: ", r.id, " ", d)
	check(bad == 0, "every link cuts a matching door in both rooms")
	check(main.room.id == "dock", "lorry entry starts in the Loading Bay")
	check(main.open_exits.size() >= 1 and main.open_exits.size() <= 2, "one or two exits open (%s)" % [main.open_exits])
	var sealed_ok := true
	for l in GbFloor.LINKS:
		if l.has("exit"):
			var d: Dictionary = main.rooms[l.a].doors.filter(func(x: Dictionary) -> bool: return x.to == l.b)[0]
			if d.sealed == (l.exit in main.open_exits):
				sealed_ok = false
	check(sealed_ok, "closed exits are sealed, open ones aren't")
	# Entries and exit zones sit on walkable floor, not inside a block.
	var space := main.get_world_2d().direct_space_state
	var blocked := []
	for rid in plan:
		var r: GbRoom = main.rooms[rid]
		var pts := []
		for e in r.data.get("entries", {}):
			pts.append(r.data.entries[e])
		for w in r.data.get("workers", []):
			pts += w.spots
		for p: Vector2 in pts:
			var q := PhysicsPointQueryParameters2D.new()
			q.position = r.origin() + p
			q.collision_mask = 1 | 8
			if not space.intersect_point(q).is_empty() or not r.inner().has_point(p):
				blocked.append("%s %s" % [rid, p])
	check(blocked.is_empty(), "entry points and worker spots are on open floor %s" % [blocked])
	check(get_tree().get_nodes_in_group("worker").size() == 12, "12 workers placed (%d)" % get_tree().get_nodes_in_group("worker").size())
	var wk: GbWorker = main.rooms["dock"].workers[0]
	check(wk.body != null and wk.has_clip("carry") and wk.has_clip("startle"), "workers use the dock worker sheet")
	check(wk._fall_textures.size() > 0, "worker falls are loaded up front")
	# Camera stays inside the room.
	var p: SlicePlayer = main.player
	p.global_position = Vector2(100, 300)
	await frames(60)
	var c: Vector2 = main.cam.position
	check(c.x >= 960 - 1 and c.y >= 540 - 1, "camera clamps at the room's top-left (%s)" % c)
	p.global_position = Vector2(3700, 2000)
	await frames(90)
	c = main.cam.position
	check(c.x <= 3840 - 960 + 1 and c.y <= 2160 - 540 + 1 and c.x > 2500, "camera scrolls and clamps at bottom-right (%s)" % c)
	# Walk east through the door into Scanning: doors lock, guards arrive.
	p.global_position = Vector2(3700, 1320)
	p.last_safe = p.global_position
	Input.action_press(&"move_right")
	for i in 120:
		await frames(1)
		if main.transitions > 0:
			break
	Input.action_release(&"move_right")
	await frames(40)
	check(main.room.id == "scan", "walked through into Goods-In Scanning")
	check(main.room.locked and main.room.enemies_left() == 3, "Scanning locks with 3 guards")
	_freeze_all()
	# Hack the security hub.
	var hub: Dictionary = main.room.points("terminal")[0]
	p.global_position = main.room.origin() + hub.p + Vector2(60, 40)
	await frames(2)
	check(not main.near_terminal().is_empty(), "hack prompt at the CRT bank")
	var ev := InputEventAction.new()
	ev.action = &"use"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(3)
	check(not main.room.locked and main.room.cleared, "hacking opens Scanning")
	# A shot makes the room's workers run for the alarm.
	var w: GbWorker = main.room.workers[1]
	p.global_position = main.room.origin() + Vector2(3600, 1300)
	p.aim_override = Vector2.LEFT
	p.fire()
	await frames(4)
	check(w.alarmed(), "a shot sends a worker running")
	w.global_position = w._goal
	await frames(3)
	check(main.alarm != "", "worker reaching the panel raises the floor alert")
	var victim: GbWorker = main.room.workers[0]
	victim.hit(10, Vector2.RIGHT)
	await frames(2)
	check(not victim.alive() and victim._clip.begins_with("fall_"), "a killed worker plays a fall (%s)" % victim._clip)
	# Other entries.
	await _load("vent")
	check(main.room.id == "scan" and main.room.locked, "vent entry drops into Scanning, which locks")
	await _load("crate")
	check(main.room.id == "store" and main.room.locked, "crate entry starts in Storage, which locks")
	await _load("lorry")
	print("greybox_test: %d passed, %d failed" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)
