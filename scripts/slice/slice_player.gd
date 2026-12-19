class_name SlicePlayer
extends CharacterBody2D

## Top-down (3/4 view) player for the roguelite slice.
## Eight-way movement with acceleration, aim follows the mouse or right stick,
## and a dash that crosses pits and low barriers. Units are 1080p pixels; the
## character is drawn ~190 px tall to match the baked-sprite target.
##
## Visuals: the Tripo courier baked at 8 facings (bake/sprite/
## courier_tripo_topdown.json). If the bake is missing, a placeholder is drawn
## in code instead.

signal fell
signal dashed
signal hurt(hp: int)
signal died

enum State { FREE, DASH, FALL, DEAD }

const LAYER_WORLD := 1
const LAYER_LOW := 8          # physics layer 4: railings, low cover
const LAYER_ENEMY := 16       # physics layer 5

@export var speed := 560.0
@export var accel := 4200.0
@export var friction := 5200.0
@export var dash_speed := 1700.0
@export var dash_time := 0.18          # 1700 * 0.18 = 306 px
@export var dash_cooldown := 0.45
@export var fall_time := 0.4
@export var pit_grace := 14.0          # feet must be this far inside a pit to fall
@export var sprite_dir := "res://art/characters/courier_topdown/"
@export var sprite_sheet := "sheet_smooth_grade50.png"
## Baked at 1440p scale; 0.75 draws the ~252 px figure at ~190 px for 1080p.
@export var sprite_scale := 0.75
## In-game speed (px/s) at which the walk clip's feet don't slide. Measured
## by eye from the bake; above it the cycle plays faster.
@export var walk_clip_speed := 330.0
@export var max_hp := 5
@export var fire_gap := 0.16           # seconds between shots
@export var shot_speed := 1500.0
@export var shot_spread := 0.05        # radians, either side
@export var hurt_invuln := 0.6         # seconds of mercy after a hit

var sprite: AnimatedSprite2D      # animation clock (not drawn)
var body: Sprite2D                 # what is drawn: the sheet, lit by 2D lights
var _clip_first := {}

var state: State = State.FREE
var aim := Vector2.RIGHT
## Tests (and later AI-driven demos) set this to bypass mouse/stick aim.
var aim_override := Vector2.ZERO
## Direction the body faces (what the sprite shows). Walking faces the walk
## direction so the legs never slide sideways; standing still faces the aim;
## face_aim() turns to the aim for a moment (shooting will call it).
var face := Vector2.RIGHT
var _aim_hold := 0.0
var last_safe := Vector2.ZERO
var falls := 0

var _dash_dir := Vector2.ZERO
var _dash_left := 0.0
var _cooldown_left := 0.0
var _trail: Array[Vector2] = []
var hp := 5
var shots := 0
var _fire_left := 0.0
var _invuln := 0.0

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = LAYER_WORLD | LAYER_LOW | LAYER_ENEMY
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()       # feet footprint, not the whole body
	cap.radius = 22.0
	cap.height = 64.0
	shape.shape = cap
	shape.rotation = PI / 2.0
	add_child(shape)
	last_safe = global_position
	hp = max_hp
	_build_sprite()

func _build_sprite() -> void:
	var meta_path := sprite_dir + "sheet_meta.json"
	if not FileAccess.file_exists(meta_path):
		return
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	var tex: Texture2D = load(sprite_dir + sprite_sheet)
	var ntex: Texture2D = load(sprite_dir + meta["files"]["smooth_normal"]) \
		if meta["files"].has("smooth_normal") else null
	var c: int = meta["smooth_cell"]
	var s := c / int(meta["pixel_cell"])
	var dirs := int(meta.get("directions", 1))
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for a in meta["animations"]:
		for d in dirs:
			var name := StringName("%s_%d" % [a["id"], d])
			frames.add_animation(name)
			frames.set_animation_loop(name, true)
			frames.set_animation_speed(name, 3.0 if a["id"] == "idle" else 5.15)
			for j in int(a["count"]):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2((int(a["first"]) + j) * c, d * c, c, c)
				frames.add_frame(name, at)
	# The AnimatedSprite2D only keeps time (which clip, which frame); it is
	# never drawn. A CanvasTexture can't take an AtlasTexture region (it draws
	# the atlas from its top-left, so every frame showed the same pose), so the
	# lit body is a Sprite2D over the whole sheet, stepped with `frame`.
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.visible = false
	add_child(sprite)
	body = Sprite2D.new()
	var ct := CanvasTexture.new()
	ct.diffuse_texture = tex
	ct.normal_texture = ntex
	body.texture = ct
	body.hframes = int(meta["frames"])
	body.vframes = dirs
	body.centered = false
	body.offset = -Vector2(meta["pivot"][0], meta["pivot"][1]) * s
	body.scale = Vector2.ONE * sprite_scale
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(body)
	for a in meta["animations"]:
		_clip_first[String(a["id"])] = int(a["first"])
	sprite.play(&"idle_0")
	_sync_body()

func _animate() -> void:
	if sprite == null:
		return
	var moving := state != State.FALL and velocity.length() > 20.0
	var name := StringName("%s_%d" % ["walk" if moving else "idle", facing8()])
	if sprite.animation != name:
		var f := sprite.frame
		sprite.play(name)
		if moving:
			sprite.frame = f   # keep the stride when the facing changes
	sprite.speed_scale = maxf(velocity.length() / walk_clip_speed, 0.6) if moving else 1.0
	# Backpedalling while facing the aim: run the walk cycle in reverse so the
	# feet push the right way. Sideways strafing would need its own clips.
	if moving and face.dot(velocity.normalized()) < -0.3:
		sprite.speed_scale = -sprite.speed_scale

## Points the drawn body at the sheet cell for the clock's current frame.
func _sync_body() -> void:
	if body == null:
		return
	var parts := String(sprite.animation).split("_")
	body.frame = int(parts[1]) * body.hframes + int(_clip_first.get(parts[0], 0)) + sprite.frame

func _process(_delta: float) -> void:
	_sync_body()

func can_dash() -> bool:
	return state == State.FREE and _cooldown_left <= 0.0

func move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")

func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_update_aim()
	_aim_hold = maxf(0.0, _aim_hold - delta)
	_update_face()
	match state:
		State.FREE:
			_free(delta)
		State.DASH:
			_dash(delta)
		State.FALL, State.DEAD:
			velocity = Vector2.ZERO
	_fire_left = maxf(0.0, _fire_left - delta)
	_invuln = maxf(0.0, _invuln - delta)
	if state == State.FREE and Input.is_action_pressed(&"fire"):
		fire()
	if body != null:
		var blink := _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0
		body.self_modulate = Color(3, 1.2, 1.2) if _invuln > hurt_invuln - 0.08 else (Color(1, 1, 1, 0.45) if blink else Color.WHITE)
	if _trail.size() > 0 and state != State.DASH:
		_trail.pop_front()
	_animate()
	queue_redraw()

func _free(delta: float) -> void:
	var dir := move_input()
	if dir.length() > 0.01:
		velocity = velocity.move_toward(dir.limit_length(1.0) * speed, accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
	if Input.is_action_just_pressed(&"dash") and _cooldown_left <= 0.0:
		start_dash(dir if dir.length() > 0.2 else aim)
		return
	if _over_pit(pit_grace):
		_start_fall()
	elif not _over_pit(-40.0):
		last_safe = global_position

## Fires one shot along the aim if the gun is ready. Returns the bullet.
func fire() -> SliceBullet:
	if state != State.FREE or _fire_left > 0.0:
		return null
	_fire_left = fire_gap
	face_aim(0.4)
	shots += 1
	var dir := aim.rotated(randf_range(-shot_spread, shot_spread))
	return SliceBullet.fire(self, global_position + aim * 40.0, dir, shot_speed, "player")

## Bullets pass through while dashing (dash i-frames) and after death.
func dodges() -> bool:
	return state == State.DASH or state == State.DEAD

func hit(dmg: int, _dir: Vector2) -> void:
	if dodges() or _invuln > 0.0:
		return
	hp = maxi(0, hp - dmg)
	_invuln = hurt_invuln
	hurt.emit(hp)
	if hp == 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		_trail.clear()
		died.emit()
		create_tween().tween_property(self, ^"modulate", Color(0.4, 0.4, 0.4, 0.5), 0.5)

func start_dash(dir: Vector2) -> void:
	if not can_dash():
		return
	state = State.DASH
	_dash_dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	_dash_left = dash_time
	collision_mask = LAYER_WORLD          # skim over railings and low cover
	_trail.clear()
	dashed.emit()

func _dash(delta: float) -> void:
	var step := minf(delta, _dash_left)
	velocity = _dash_dir * dash_speed
	move_and_collide(velocity * step)
	_trail.append(global_position)
	_dash_left -= step
	if _dash_left <= 0.0:
		state = State.FREE
		_cooldown_left = dash_cooldown
		velocity = _dash_dir * speed      # carry momentum out of the dash
		collision_mask = LAYER_WORLD | LAYER_LOW | LAYER_ENEMY
		_resolve_low_overlap()
		if _over_pit(pit_grace):
			_start_fall()

## Ending a dash on top of a railing would trap the player inside it.
## Push forward along the dash until clear (bounded, so it can't run away).
func _resolve_low_overlap() -> void:
	for i in 24:
		if not test_move(global_transform, Vector2.ZERO):
			return
		global_position += _dash_dir * 6.0

func _over_pit(margin: float) -> bool:
	for pit in get_tree().get_nodes_in_group("pit"):
		var r: Rect2 = pit.rect.grow(-margin)
		if r.has_area() and r.has_point(global_position):
			return true
	return false

func _start_fall() -> void:
	state = State.FALL
	velocity = Vector2.ZERO
	falls += 1
	fell.emit()
	var tw := create_tween()
	tw.tween_property(self, ^"scale", Vector2(0.1, 0.1), fall_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		global_position = last_safe
		scale = Vector2.ONE
		state = State.FREE)

func _update_aim() -> void:
	if aim_override != Vector2.ZERO:
		aim = aim_override.normalized()
		return
	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down") \
		if InputMap.has_action(&"aim_left") else Vector2.ZERO
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if pad.length() > SliceInput.STICK_DEADZONE:
		aim = pad.normalized()
	elif stick.length() > 0.0:
		aim = stick.normalized()
	elif is_inside_tree() and get_viewport() != null:
		var to_mouse := get_global_mouse_position() - global_position - Vector2(0, -95)
		if to_mouse.length() > 8.0:
			aim = to_mouse.normalized()

## Eight-way facing index (0 = east, counter-clockwise in screen terms), the
## same split the sprite bake will render.
func facing8() -> int:
	return int(round(fposmod(-face.angle(), TAU) / (TAU / 8.0))) % 8

## Face the aim for `seconds`, even while walking (e.g. when firing).
func face_aim(seconds: float) -> void:
	_aim_hold = maxf(_aim_hold, seconds)

func _update_face() -> void:
	if state == State.DASH:
		face = _dash_dir
	elif _aim_hold > 0.0:
		face = aim
	elif state == State.FREE and velocity.length() > 20.0:
		face = velocity.normalized()
	elif state == State.FREE:
		face = aim

# --- placeholder drawing ----------------------------------------------------

const C_SHADOW := Color(0, 0, 0, 0.45)
const C_COAT := Color("3a3f4b")
const C_TRIM := Color("e8a33d")     # sodium amber
const C_VISOR := Color("3fd8e0")    # cyan accent
const C_SKIN := Color("b98a6a")

func _draw() -> void:
	for i in _trail.size():
		var a := float(i + 1) / float(_trail.size() + 1) * 0.35
		draw_circle(_trail[i] - global_position + Vector2(0, -95), 34.0, Color(C_VISOR, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 40.0, C_SHADOW)
	draw_set_transform(Vector2.ZERO)
	if sprite != null:
		if state == State.DASH:
			draw_arc(Vector2(0, -95), 80.0, 0, TAU, 32, Color(C_VISOR, 0.6), 3.0)
		return
	var up := aim.y < -0.3                     # facing away from camera
	var gun_side := 1.0 if aim.x >= 0.0 else -1.0
	# legs, body, head: ~190 px from feet to crown
	draw_rect(Rect2(-22, -70, 18, 70), C_COAT.darkened(0.3))
	draw_rect(Rect2(4, -70, 18, 70), C_COAT.darkened(0.3))
	draw_rect(Rect2(-32, -145, 64, 85), C_COAT)
	draw_rect(Rect2(-32, -82, 64, 8), C_TRIM)
	draw_circle(Vector2(0, -165), 26.0, C_SKIN if not up else C_COAT.darkened(0.2))
	if not up:
		draw_rect(Rect2(-18 + gun_side * 4, -172, 36, 9), C_VISOR)
	var hand := Vector2(gun_side * 26, -118)
	draw_line(hand, hand + aim * 58.0, C_TRIM, 8.0)
	if state == State.DASH:
		draw_arc(Vector2(0, -95), 70.0, 0, TAU, 32, Color(C_VISOR, 0.6), 3.0)
