extends Node

## Two test layers.
##
## STATIC: interrogates the room graph without running the game — reachability,
## dangling doors, missing spawn markers, and rooms that overlap in building
## space. This is the class of bug that hand-authored metroidvania maps are
## famous for and playtesting is bad at finding.
##
## RUNTIME: drives the real game through a real door transition.

var _main: Node
var _player: Walker
var _frame := 0
var _start_x := 0.0
var _failures: Array[String] = []
var _checks := 0

func _ready() -> void:
	_static_checks()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_player = _main.get_node("Player")

# --- static -----------------------------------------------------------------

func _static_checks() -> void:
	print("-- room graph --")
	var ok := true
	for edge in RoomsData.EDGES:
		if not RoomsData.ROOMS.has(edge["from"]) or not RoomsData.ROOMS.has(edge["to"]):
			ok = false
	_check("every door points at a room that exists", ok)

	var reached := RoomsData.reachable_from("hall")
	var unreachable: Array = []
	for id in RoomsData.ROOMS.keys():
		if not reached.has(id):
			unreachable.append(id)
	_check("every room is reachable from the hall",
		unreachable.is_empty(), "orphans=%s" % str(unreachable))

	# Rooms are placed in building coordinates, so two rooms on the same floor
	# must not occupy the same space.
	var overlaps: Array = []
	var ids: Array = RoomsData.ROOMS.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = RoomsData.ROOMS[ids[i]]
			var b: Dictionary = RoomsData.ROOMS[ids[j]]
			if a["floor"] != b["floor"]:
				continue
			var ra := Rect2(a["origin"], a["footprint"])
			var rb := Rect2(b["origin"], b["footprint"])
			if ra.intersects(rb):
				overlaps.append("%s/%s" % [ids[i], ids[j]])
	_check("no two rooms overlap in the floorplan",
		overlaps.is_empty(), "overlapping=%s" % str(overlaps))

	# Every inbound edge names a spawn marker that actually exists.
	var missing: Array = []
	for edge in RoomsData.EDGES:
		var scene_path: String = RoomsData.ROOMS[edge["to"]]["scene"]
		var inst := (load(scene_path) as PackedScene).instantiate()
		if inst.get_node_or_null("Spawns/%s" % edge["spawn"]) == null:
			missing.append("%s:%s" % [edge["to"], edge["spawn"]])
		inst.free()
	_check("every door's spawn marker exists in the target room",
		missing.is_empty(), "missing=%s" % str(missing))
	print("-- runtime --")

# --- runtime ----------------------------------------------------------------

func _act(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)

func _physics_process(_delta: float) -> void:
	_frame += 1
	match _frame:
		5:
			_check("game boots into the hall", _main._room_id == "hall", _main._room_id)
			_check("player is placed on the ground floor",
				absf(_player.global_position.y - 470.0) < 2.0,
				"y=%.1f" % _player.global_position.y)
			_check("the 1F balcony doors exist and are locked",
				_main._room.get_node("Doors/Door1F_A").locked
					and _main._room.get_node("Doors/Door1F_B").locked)
			_start_x = _player.global_position.x
			Input.action_press("move_right")
		40:
			_check("walking moves the player",
				_player.global_position.x > _start_x + 15.0,
				"dx=%.1f" % (_player.global_position.x - _start_x))
			Input.action_release("move_right")
			# Stand at the collapsed grand staircase and try to go up.
			_player.global_position = Vector2(1700, 470)
		48:
			_act("look_up")
		54:
			_check("blocked staircase refuses and explains",
				_main._message.text != "" and absf(_player.global_position.y - 470.0) < 2.0,
				"msg='%s' y=%.1f" % [_main._message.text, _player.global_position.y])
			_player.global_position = Vector2(200, 470)
		62:
			_check("standing at a door shows its prompt",
				_main._prompt.text.contains("West Office"), "prompt='%s'" % _main._prompt.text)
			_act("interact")
		200:
			_check("the door transition changed room",
				_main._room_id == "west_office", _main._room_id)
			_check("player is free again after the transition",
				_player.state == Walker.State.FREE, "state=%d" % _player.state)
			_check("player arrived at the named spawn",
				absf(_player.global_position.x - 190.0) < 3.0,
				"x=%.1f" % _player.global_position.x)
			_check("player scale restored after the depth tween",
				_player.scale.is_equal_approx(Vector2.ONE), "scale=%s" % _player.scale)
			_finish()

func _check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  PASS  ", label)
	else:
		print("  FAIL  ", label, ("  (%s)" % detail) if detail != "" else "")
		_failures.append(label)

func _finish() -> void:
	print("")
	if _failures.is_empty():
		print("%d/%d checks passed" % [_checks, _checks])
	else:
		print("%d of %d checks FAILED" % [_failures.size(), _checks])
	get_tree().quit(0 if _failures.is_empty() else 1)
