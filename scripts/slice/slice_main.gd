extends Node2D

## Entry point for the roguelite core slice.
## Step 1: movement. Step 2: two rooms with Isaac-style doors.
##
## One room is one screen. Walk through a door gap and the camera slides to the
## next room while the player is held still, then the room reacts: a combat
## room that isn't cleared locks its doors until it's cleared or hacked.

const SLIDE := 0.35
const HACK_RANGE := 110.0
## Ambient light: the room is dark; lamps, screens and alarms do the lighting.
const AMBIENT := Color(0.24, 0.26, 0.37)

var rooms := {}            # id -> SliceRoom
var room: SliceRoom        # the room the camera shows
var player: SlicePlayer
var cam: Camera2D
var transitions := 0
var _sliding := false
var _hud: Label
var _prompt: Label
var _banner: Label
var _feel: Label
var dead := false

func _ready() -> void:
	SliceInput.ensure()
	# Draws moving things between the physics steps, so they don't
	# judder on a faster monitor. The room, camera and effects place themselves.
	get_tree().physics_interpolation = true
	Engine.physics_ticks_per_second = 120      # half the wait between a press and the move
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	y_sort_enabled = true      # player sorts against baked props by feet
	var dark := CanvasModulate.new()
	dark.color = AMBIENT
	add_child(dark)
	var plan := SliceFloor.rooms()
	for rid in plan:
		var r := SliceRoom.new(rid, plan[rid])
		rooms[rid] = r
		add_child(r)
	room = rooms[SliceFloor.START]
	player = SlicePlayer.new()
	player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	player.position = room.origin() + room.data.spawn
	add_child(player)
	player.died.connect(_on_player_died)
	cam = Camera2D.new()
	add_child(SliceFx.new(cam))
	var bullets := Node2D.new()
	bullets.name = "Bullets"
	bullets.z_index = 5            # tracers fly above props and heads
	bullets.add_to_group("bullet_layer")
	add_child(bullets)
	cam.position = room.origin() + SliceRoom.SIZE / 2.0
	add_child(cam)
	cam.make_current()
	_add_vignette()
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	layer.add_child(SliceReticle.new(player))
	_hud = _label(layer, Vector2(80, 1026), 24)
	_prompt = _label(layer, Vector2(80, 975), 30)
	_banner = _label(layer, Vector2(0, 470), 72)
	_banner.size = Vector2(1920, 140)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", Color("e0384a"))

	_feel = _label(layer, Vector2(1040, 1026), 24)
	_feel.size = Vector2(800, 34)
	_feel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _on_player_died() -> void:
	dead = true
	_banner.text = "BODY DESTROYED\n[R] jack in a new body"

## Darkened corners and faint grain over the whole screen, under the HUD.
func _add_vignette() -> void:
	var vl := CanvasLayer.new()
	vl.layer = 1
	add_child(vl)
	var rect := ColorRect.new()
	rect.size = SliceRoom.SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float strength = 0.55;
uniform float grain = 0.035;
void fragment() {
	vec2 d = UV - vec2(0.5);
	d.x *= 1.6;
	float v = smoothstep(0.35, 0.95, length(d));
	float n = fract(sin(dot(UV * 1000.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	COLOR = vec4(vec3(n), 0.0) * 0.0 + vec4(0.0, 0.0, 0.02, v * strength + (n - 0.5) * grain);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	rect.material = m
	vl.add_child(rect)

func _label(layer: CanvasLayer, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("e8a33d"))
	layer.add_child(l)
	return l

func room_at(p: Vector2) -> SliceRoom:
	for r: SliceRoom in rooms.values():
		if r.rect().has_point(p):
			return r
	return null

func _physics_process(_delta: float) -> void:
	if _sliding:
		return
	var here := room_at(player.global_position)
	if here != null and here != room and player.state == SlicePlayer.State.FREE:
		_enter(here)

func _enter(to: SliceRoom) -> void:
	var from := room
	_sliding = true
	transitions += 1
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var side := _side_into(from, to)
	var tw := create_tween().set_parallel()
	tw.tween_property(cam, ^"position", to.origin() + SliceRoom.SIZE / 2.0, SLIDE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(player, ^"global_position", to.origin() + SliceRoom.arrival_point(side), SLIDE)
	await tw.finished
	room = to
	player.last_safe = player.global_position
	player.set_physics_process(true)
	_sliding = false
	room.lock()

## Which wall of `to` the player comes through, from the rooms' grid cells.
func _side_into(from: SliceRoom, to: SliceRoom) -> String:
	var d := from.cell - to.cell
	if d.x > 0: return "east"
	if d.x < 0: return "west"
	if d.y > 0: return "south"
	return "north"

func near_terminal() -> SliceRoom:
	for t in get_tree().get_nodes_in_group("terminal"):
		var r: SliceRoom = t.get_meta("room")
		if r == room and not r.cleared and t.global_position.distance_to(player.global_position) < HACK_RANGE:
			return r
	return null

func _process(_delta: float) -> void:
	var state := "   DOORS LOCKED" if room.locked else ""
	var left := room.enemies_left()
	if left > 0:
		state += "   HOSTILES %d" % left
	var pips := "■".repeat(player.hp) + "□".repeat(player.max_hp - player.hp)
	if player.kit["rounds"] > 0:
		pips += "   ROUNDS " + "▮".repeat(player.rounds) + "▯".repeat(player.kit["rounds"] - player.rounds)
	_hud.text = "BODY %s   %s%s   WASD move · LMB fire · F strike · Space dash · E use" % [
		pips, room.data.title, state]
	_feel.text = "[V] %s   [Q] %s   [Tab] FEEL %d/%d: %s" % ["LIVE 3D" if SliceKit.live else "SPRITES", player.kit["name"], SliceFeel.level + 1, SliceFeel.PRESETS.size(), SliceFeel.title()]
	var t := near_terminal()
	_prompt.text = "[E] Hack terminal: open the doors" if t else ""

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
	if event.is_action_pressed(&"feel"):
		SliceFeel.next()
		player.apply_feel()
	if event.is_action_pressed(&"body") and player.state == SlicePlayer.State.FREE:
		SliceKit.next()
		player.change_body()
	if event.is_action_pressed(&"live") and player.state == SlicePlayer.State.FREE:
		SliceKit.live = not SliceKit.live
		player.change_body()
	if event.is_action_pressed(&"use") and not dead:
		var t := near_terminal()
		if t:
			t.unlock()
