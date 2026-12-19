class_name SliceEnemy
extends CharacterBody2D

## Security guard, the slice's first enemy.
## Keeps a medium range, circles the player while it can see them, closes in
## when it can't, and fires telegraphed shots: a red laser for AIM_TIME, then a
## slow bullet you can sidestep or dash through.
##
## Visual: Kev's Tripo guard baked at 8 facings (bake/sprite/guard_topdown.json)
## with Mixamo rifle clips: aim idle, walk, fire, strafe left/right, hit, death.
## Falls back to the courier sheet tinted red if the bake is missing.

signal died(enemy: SliceEnemy)

enum State { WAKE, MOVE, AIM, DEAD }

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_LOW := 8
const AIM_TIME := 0.45
const WAKE_TIME := 0.7
const GUN := Vector2(0, -SliceBullet.GUN_H)
const HURT_R := 52.0

@export var max_hp := 4
@export var speed := 220.0
@export var range_min := 380.0
@export var range_max := 580.0
@export var shot_speed := 720.0
@export var shot_gap := Vector2(1.3, 2.0)     # seconds between shots, random
@export var tint := Color(1.0, 0.5, 0.45)

var hp := 4
var state: State = State.WAKE
var target: Node2D
var face := Vector2.DOWN
var aim_dir := Vector2.DOWN
var shots := 0
var _t := 0.0
var _shot_in := 1.0
var _strafe := 1.0
var _strafe_in := 1.0
var _flash := 0.0
var _knock := Vector2.ZERO
var _sees := false
var _laser_end := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

var body: Sprite2D
var _meta := {}
var _clip_first := {}
var _clip_count := {}
var _anim_t := 0.0

func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 16
	collision_mask = LAYER_WORLD | LAYER_LOW | LAYER_PLAYER | 16
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 24.0
	cap.height = 66.0
	shape.shape = cap
	shape.rotation = PI / 2.0
	add_child(shape)
	# Bullets judge hits against a wider hurtbox than the feet, so a shot at
	# the body you can see connects. The player keeps the small one: dodges
	# feel generous, hits feel fair.
	var hurt := Area2D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 16
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hs := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = HURT_R
	hs.shape = circ
	hurt.add_child(hs)
	add_child(hurt)
	hp = max_hp
	_rng.randomize()
	_shot_in = WAKE_TIME + _rng.randf_range(0.3, 1.0)
	_strafe = 1.0 if _rng.randf() < 0.5 else -1.0
	if target == null:
		target = get_tree().get_first_node_in_group("player")
	_build_sprite()
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, WAKE_TIME * 0.6)

## Clip -> [native frames per second, floor speed in px/s it was authored
## at]. Moving clips speed up with the guard so the feet don't slide.
## Speeds come from the Mixamo root motion (1 m ~ 105 px at 1080p).
const CLIP_RATE := {
	"idle": [2.0, 0.0], "walk": [5.85, 101.0], "fire": [11.0, 0.0],
	"strafe_r": [12.0, 333.0], "strafe_l": [15.0, 284.0],
	"hit": [5.0, 0.0], "death": [6.0, 0.0],
}
const ONE_SHOT := ["fire", "hit", "death"]

var _clip := "idle"
var _clip_hold := 0.0        # seconds a one-shot clip keeps the body

func _build_sprite() -> void:
	var dir := "res://art/characters/guard_topdown/"
	var sheet := "sheet_smooth_grade50.png"
	var tinted := false
	if not FileAccess.file_exists(dir + "sheet_meta.json"):
		dir = "res://art/characters/courier_topdown/"       # old placeholder
		tinted = true
		if not FileAccess.file_exists(dir + "sheet_meta.json"):
			return
	if not tinted:
		tint = Color.WHITE
	_meta = JSON.parse_string(FileAccess.get_file_as_string(dir + "sheet_meta.json"))
	var ct := CanvasTexture.new()
	ct.diffuse_texture = load(dir + sheet)
	if _meta["files"].has("smooth_normal"):
		ct.normal_texture = load(dir + _meta["files"]["smooth_normal"])
	body = Sprite2D.new()
	body.texture = ct
	body.hframes = int(_meta["frames"])
	body.vframes = int(_meta.get("directions", 1))
	body.centered = false
	var s: int = int(_meta["smooth_cell"]) / int(_meta["pixel_cell"])
	body.offset = -Vector2(_meta["pivot"][0], _meta["pivot"][1]) * s
	body.scale = Vector2.ONE * 0.75
	body.self_modulate = tint
	add_child(body)
	for a in _meta["animations"]:
		_clip_first[String(a["id"])] = int(a["first"])
		_clip_count[String(a["id"])] = int(a["count"])

func has_clip(id: String) -> bool:
	return _clip_count.has(id)

## Starts a clip that plays once and holds the body for `hold` seconds.
func _play_once(id: String, hold: float) -> void:
	if not has_clip(id):
		return
	_clip = id
	_anim_t = 0.0
	_clip_hold = hold

func alive() -> bool:
	return state != State.DEAD

func dodges() -> bool:
	return state == State.DEAD

func hit(dmg: int, dir: Vector2) -> void:
	if state == State.DEAD:
		return
	hp -= dmg
	_flash = 0.12
	_knock = dir * 260.0
	if hp <= 0:
		_die()
	elif state != State.AIM:
		_play_once("hit", 0.3)
	elif state == State.WAKE:
		state = State.MOVE

func _die() -> void:
	state = State.DEAD
	$Hurtbox.collision_layer = 0
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	died.emit(self)
	_play_once("death", 99.0)
	var tw := create_tween()
	tw.tween_interval(1.6 if has_clip("death") else 0.0)   # let the fall play
	tw.tween_property(self, ^"modulate", Color(0.3, 0.3, 0.3, 0.0), 0.6)
	tw.tween_callback(queue_free)

func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	if state == State.DEAD:
		_animate(delta)
		return
	if target == null or not is_instance_valid(target):
		return
	var to := target.global_position - global_position
	var dist := to.length()
	_sees = _line_clear(global_position, target.global_position)
	match state:
		State.WAKE:
			velocity = Vector2.ZERO
			face = to.normalized()
			if _t >= WAKE_TIME:
				state = State.MOVE
		State.MOVE:
			_move(delta, to, dist)
			_shot_in -= delta
			if _shot_in <= 0.0 and _sees and dist < range_max * 1.4:
				state = State.AIM
				_t = 0.0
				aim_dir = to.normalized()
		State.AIM:
			velocity = velocity.move_toward(Vector2.ZERO, 2000.0 * delta)
			# track slowly, so a sidestep during the telegraph still dodges
			aim_dir = aim_dir.slerp(to.normalized(), minf(1.0, 4.0 * delta))
			face = aim_dir
			_laser_end = _ray_end(global_position, global_position + aim_dir * 1600.0)
			if _t >= AIM_TIME:
				SliceBullet.fire(self, global_position + aim_dir * 40.0, aim_dir, shot_speed, "enemy")
				_play_once("fire", 0.3)
				shots += 1
				_shot_in = _rng.randf_range(shot_gap.x, shot_gap.y)
				state = State.MOVE
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, 2400.0 * delta)
	move_and_slide()
	velocity -= _knock
	_animate(delta)
	queue_redraw()

func _move(delta: float, to: Vector2, dist: float) -> void:
	var dir := to.normalized()
	var want := Vector2.ZERO
	if not _sees:
		want = dir                                  # close in round cover
	elif dist > range_max:
		want = dir
	elif dist < range_min:
		want = -dir
	else:
		_strafe_in -= delta
		if _strafe_in <= 0.0:
			_strafe_in = _rng.randf_range(0.9, 1.8)
			_strafe = -_strafe
		want = dir.orthogonal() * _strafe
	if get_slide_collision_count() > 0 and want != Vector2.ZERO:
		want = (want + get_slide_collision(0).get_normal() * 0.8).normalized()
	velocity = velocity.move_toward(want * speed, 1800.0 * delta)
	aim_dir = dir
	face = dir if _sees or velocity.length() < 20.0 else velocity.normalized()

func _line_clear(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, LAYER_WORLD | LAYER_LOW, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _ray_end(a: Vector2, b: Vector2) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(a, b, LAYER_WORLD | LAYER_LOW | LAYER_PLAYER, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return b if hit.is_empty() else hit.position

func facing8() -> int:
	return int(round(fposmod(-face.angle(), TAU) / (TAU / 8.0))) % 8

func _animate(delta: float) -> void:
	if body == null:
		return
	_clip_hold -= delta
	var v := velocity.length()
	if _clip_hold <= 0.0:
		if v < 20.0:
			_clip = "idle"
		else:
			# Sideways to the facing: strafe clips (screen y is down, so a
			# positive cross product is the guard's right). Otherwise walk,
			# reversed when backing off.
			var side := face.cross(velocity / v)
			if absf(side) > 0.6 and has_clip("strafe_r"):
				_clip = "strafe_r" if side > 0.0 else "strafe_l"
			else:
				_clip = "walk"
	var rate: Array = CLIP_RATE.get(_clip, [5.0, 0.0])
	var k := 1.0
	if float(rate[1]) > 0.0:
		k = maxf(v / float(rate[1]), 0.5)
		if _clip == "walk" and face.dot(velocity) < 0.0:
			k = -k
	_anim_t += delta * float(rate[0]) * k
	var n: int = _clip_count.get(_clip, _clip_count.get("idle", 1))
	var i: int
	if _clip in ONE_SHOT:
		i = clampi(int(_anim_t), 0, n - 1)        # play once, hold the last frame
	else:
		i = posmod(int(floor(_anim_t)), n)
	body.frame = facing8() * body.hframes + int(_clip_first.get(_clip, _clip_first.get("idle", 0))) + i
	body.self_modulate = Color(4, 4, 4) if _flash > 0.0 and state != State.DEAD else tint

func _draw() -> void:
	if state == State.DEAD:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	if state == State.AIM:
		var k := _t / AIM_TIME
		var end := _laser_end - global_position
		draw_line(GUN, end + GUN, Color(3.0, 0.3, 0.3, 0.25 + 0.5 * k), 1.5 + 3.0 * k)
		draw_circle(end + GUN, 4.0 + 4.0 * k, Color(3.0, 0.4, 0.4, 0.8))
	if body == null:
		draw_rect(Rect2(-30, -170, 60, 170), Color(4, 4, 4) if _flash > 0.0 else Color("7a2a2a"))
