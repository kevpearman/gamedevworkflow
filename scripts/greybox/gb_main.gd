extends Node2D

## Freight Receiving greybox: every room discussed so far, blocked out with
## labelled placeholder shapes (GbFloor). Rooms are bigger than a screen and
## the camera follows the runner inside the room, clamped to its walls.
##
## Keys: 1/2/3 restart at the lorry / vent / crate entry. R restarts and
## re-rolls which exits are open. Tab toggles the big map. E uses terminals
## and exits.

const SLIDE := 0.35
const HACK_RANGE := 120.0
const VIEW := Vector2(1920, 1080)
const LOOKAHEAD := 160.0

static var entry := "lorry"

var rooms := {}            # id -> GbRoom
var room: GbRoom
var player: SlicePlayer
var cam: Camera2D
var transitions := 0
var open_exits: Array = []
var alarm := ""
var dead := false
var finished := ""
var _sliding := false
var _hud: Label
var _prompt: Label
var _banner: Label
var _map: GbMinimap
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("gb_main")
	SliceInput.ensure()
	y_sort_enabled = true
	_rng.randomize()
	_roll_exits()
	var plan := GbFloor.rooms()
	var doors := _doors(plan)
	for rid in plan:
		var r := GbRoom.new(rid, plan[rid])
		r.doors = doors.get(rid, [])
		rooms[rid] = r
		add_child(r)
	for r: GbRoom in rooms.values():
		r.spawn_workers()
	var e: Dictionary = GbFloor.ENTRIES[entry]
	room = rooms[e.room]
	room.visited = true
	player = SlicePlayer.new()
	player.position = room.origin() + room.data.entries[entry]
	add_child(player)
	player.died.connect(func() -> void:
		dead = true
		_banner.text = "BODY DESTROYED\n[R] jack in a new body")
	var bullets := Node2D.new()
	bullets.name = "Bullets"
	bullets.z_index = 5
	bullets.add_to_group("bullet_layer")
	add_child(bullets)
	cam = Camera2D.new()
	add_child(cam)
	cam.position = cam_target()
	cam.make_current()
	room.lock()
	_build_hud()

## One or two of the three exits are open each run (FREIGHT-FLOOR-DESIGN.md).
func _roll_exits() -> void:
	var ids := GbFloor.EXITS.keys()
	ids.shuffle()
	open_exits = ids.slice(0, 1 + _rng.randi_range(0, 1))

## Door lists per room from the floor links: same world span on both sides.
func _doors(plan: Dictionary) -> Dictionary:
	var out := {}
	for l in GbFloor.LINKS:
		var a: Dictionary = plan[l.a]
		var b: Dictionary = plan[l.b]
		var ra := Rect2(a.origin, a.size)
		var rb := Rect2(b.origin, b.size)
		var sa: String
		var sb: String
		if is_equal_approx(ra.end.x, rb.position.x):
			sa = "east"; sb = "west"
		elif is_equal_approx(rb.end.x, ra.position.x):
			sa = "west"; sb = "east"
		elif is_equal_approx(ra.end.y, rb.position.y):
			sa = "south"; sb = "north"
		elif is_equal_approx(rb.end.y, ra.position.y):
			sa = "north"; sb = "south"
		else:
			push_error("link %s-%s: rooms don't share a wall" % [l.a, l.b])
			continue
		var sealed: bool = l.has("exit") and not (l.exit in open_exits)
		var t: String = l.get("label", "")
		if l.has("exit"):
			t = GbFloor.EXITS[l.exit].to_upper() + (" (closed this run)" if sealed else "")
		for pair in [[l.a, sa, ra, l.b], [l.b, sb, rb, l.a]]:
			var r: Rect2 = pair[2]
			var horiz: bool = pair[1] == "north" or pair[1] == "south"
			var off := r.position.x if horiz else r.position.y
			if not out.has(pair[0]):
				out[pair[0]] = []
			out[pair[0]].append({"side": pair[1], "a": float(l.span[0]) - off, "b": float(l.span[1]) - off,
				"to": pair[3], "sealed": sealed, "t": t})
	return out

# --- camera and rooms ----------------------------------------------------------

## Camera centre: the runner plus a little lookahead towards the aim, clamped
## so the view never leaves the current room.
func cam_target() -> Vector2:
	var want := player.global_position + Vector2(0, -60) + player.aim * LOOKAHEAD
	return clamp_to(room, want)

func clamp_to(r: GbRoom, p: Vector2) -> Vector2:
	var lo := r.origin() + VIEW / 2.0
	var hi := r.origin() + r.size - VIEW / 2.0
	return Vector2(clampf(p.x, lo.x, maxf(lo.x, hi.x)), clampf(p.y, lo.y, maxf(lo.y, hi.y)))

func room_at(p: Vector2) -> GbRoom:
	for r: GbRoom in rooms.values():
		if r.rect().has_point(p):
			return r
	return null

func _physics_process(delta: float) -> void:
	if _sliding:
		return
	var here := room_at(player.global_position)
	if here != null and here != room and player.state == SlicePlayer.State.FREE:
		_enter(here)
		return
	cam.position = cam.position.lerp(cam_target(), 1.0 - exp(-8.0 * delta))

func _enter(to: GbRoom) -> void:
	_sliding = true
	transitions += 1
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var arrive := _arrival(to, player.global_position)
	room = to
	room.visited = true
	var tw := create_tween().set_parallel()
	tw.tween_property(cam, ^"position", clamp_to(to, arrive + player.aim * LOOKAHEAD), SLIDE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player, ^"global_position", arrive, SLIDE)
	await tw.finished
	player.last_safe = player.global_position
	player.set_physics_process(true)
	_sliding = false
	if to.data.has("alarm_on_enter"):
		raise_alarm(to.data.alarm_on_enter)
	room.lock()

## Where the runner stands after stepping through into `to`: just inside the
## wall they crossed, at the same point along it.
func _arrival(to: GbRoom, p: Vector2) -> Vector2:
	var inner := to.inner()
	inner.position += to.origin()
	var q := Vector2(clampf(p.x, inner.position.x + 40, inner.end.x - 40), clampf(p.y, inner.position.y + 40, inner.end.y - 40))
	if p.x < inner.position.x: q.x = inner.position.x + 70
	elif p.x > inner.end.x: q.x = inner.end.x - 70
	if p.y < inner.position.y: q.y = inner.position.y + 70
	elif p.y > inner.end.y: q.y = inner.end.y - 50
	return q

func raise_alarm(why: String) -> void:
	if alarm == "":
		alarm = why

# --- use: terminals and exits --------------------------------------------------

func near_terminal() -> Dictionary:
	if room.cleared:
		return {}
	for p in room.points("terminal"):
		if p.hack and (room.origin() + p.p).distance_to(player.global_position) < HACK_RANGE + 40:
			return p
	return {}

func at_exit() -> String:
	if not room.data.has("exit"):
		return ""
	var z: Rect2 = room.data.exit.zone
	z.position += room.origin()
	return room.data.exit.id if z.has_point(player.global_position) else ""

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_R: get_tree().reload_current_scene()
			KEY_1: _restart_at("lorry")
			KEY_2: _restart_at("vent")
			KEY_3: _restart_at("crate")
			KEY_TAB: _map.big = not _map.big
	if event.is_action_pressed(&"use") and not dead:
		if not near_terminal().is_empty():
			room.unlock()
		elif at_exit() != "":
			finished = GbFloor.EXITS[at_exit()]

func _restart_at(e: String) -> void:
	entry = e
	get_tree().reload_current_scene()

# --- HUD -----------------------------------------------------------------------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.55)
	back.position = Vector2(0, 0)
	back.size = Vector2(1920, 92)
	layer.add_child(back)
	_hud = _label(layer, Vector2(24, 8), 22)
	_prompt = _label(layer, Vector2(80, 975), 30)
	_banner = _label(layer, Vector2(0, 440), 64)
	_banner.size = Vector2(1920, 200)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", Color("e0384a"))
	_map = GbMinimap.new(self)
	layer.add_child(_map)

func _label(layer: CanvasLayer, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("e8a33d"))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	layer.add_child(l)
	return l

func _process(_delta: float) -> void:
	var exits := []
	for x in open_exits:
		exits.append(GbFloor.EXITS[x])
	var state := ""
	if room.locked:
		state += "   DOORS LOCKED"
	var left := room.enemies_left()
	if left > 0:
		state += "   HOSTILES %d" % left
	var pips := "■".repeat(player.hp) + "□".repeat(player.max_hp - player.hp)
	_hud.text = "GREYBOX  %s (%s, %s)   BODY %s%s\nEntry: %s   Exits open: %s   %s\n1/2/3 restart at lorry/vent/crate · R re-roll exits · Tab map · WASD · mouse aim · LMB fire · Space dash · E use" % [
		room.title(), room.data.get("size_name", ""), room.data.get("status", ""), pips, state,
		GbFloor.ENTRIES[entry].title, ", ".join(exits),
		("FLOOR ALERT: " + alarm) if alarm != "" else ""]
	_hud.add_theme_color_override("font_color", Color("e0384a") if alarm != "" else Color("e8a33d"))
	var t := near_terminal()
	var ex := at_exit()
	if not t.is_empty():
		_prompt.text = "[E] Hack: " + t.t.split("\n")[0]
	elif ex != "":
		_prompt.text = "[E] Take the %s  (needs: %s)" % [GbFloor.EXITS[ex], room.data.exit.needs]
	else:
		_prompt.text = ""
	if finished != "" and not dead:
		_banner.add_theme_color_override("font_color", Color("4ad07a"))
		_banner.text = "EXIT: %s\nnext floor not built yet · [R] run again" % finished
