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
const FLINCH_DAMAGE := 2                # this much while it aims spoils the shot
const BODY_SIZE := Vector2(92, 195)      # the figure as drawn, feet at the bottom
const KNOCK_DRAG := 2400.0
const SLAM_SPEED := 300.0               # thrown into scenery faster than this hurts
const SHEET_DIR := "res://art/characters/guard_topdown/"
const FALL_DIR := "res://art/characters/guard_fall_topdown/"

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
var _stagger := 0.0          # seconds it can't move or shoot
var _aim_damage := 0         # taken since it started this aim
var _thrown := false         # flying from a strike or a kill
var _landed := false         # dead and down
var _sees := false
var _laser_end := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

var body: Sprite2D
var _meta := {}
var _per_facing := 0          # frames per facing, padding included
var _clip_first := {}
var _clip_count := {}
## The fall sheet's textures, loaded up front and held. Loading them at the
## moment of death stalled the game for several frames, right on the kill.
var _fall_textures: Array[Texture2D] = []
var _anim_t := 0.0

func _ready() -> void:
	add_to_group("enemy")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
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
	"hit": [5.0, 0.0],
	"fall_back": [9.0, 0.0], "fall_fold": [8.0, 0.0], "fall_forward": [9.0, 0.0],
}
const ONE_SHOT := ["fire", "hit", "fall_back", "fall_fold", "fall_forward"]
const DOWN_FRAME := 4.0                 # of a fall: the body is on the floor

var _clip := "idle"
var _clip_hold := 0.0        # seconds a one-shot clip keeps the body

func _build_sprite() -> void:
	var dir := SHEET_DIR
	var tinted := false
	if not FileAccess.file_exists(dir + "sheet_meta.json"):
		dir = "res://art/characters/courier_topdown/"       # old placeholder
		tinted = true
		if not FileAccess.file_exists(dir + "sheet_meta.json"):
			return
	if not tinted:
		tint = Color.WHITE
	body = Sprite2D.new()
	body.centered = false
	body.scale = Vector2.ONE * 0.75
	body.self_modulate = tint
	add_child(body)
	_load_sheet(dir)
	_fall_textures = SliceEnemy.sheet_textures(FALL_DIR)

## Colour, normal and glow textures of a baked sheet; empty if it isn't there.
static func sheet_textures(dir: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for f in ["sheet_smooth_grade50.png", "sheet_smooth_normal.png", "sheet_smooth_glow.png"]:
		if ResourceLoader.exists(dir + f):
			out.append(load(dir + f))
	return out

func _load_sheet(dir: String) -> void:
	_meta = JSON.parse_string(FileAccess.get_file_as_string(dir + "sheet_meta.json"))
	var ct := CanvasTexture.new()
	ct.diffuse_texture = load(dir + "sheet_smooth_grade50.png")
	if _meta["files"].has("smooth_normal"):
		ct.normal_texture = load(dir + _meta["files"]["smooth_normal"])
	body.texture = ct
	body.frame = 0                    # sheets differ in size: keep it in range
	body.hframes = int(_meta.get("columns", _meta["frames"]))
	var wrap := int(_meta.get("sheet_rows", 1))
	body.vframes = int(_meta.get("directions", 1)) * wrap
	_per_facing = body.hframes * wrap
	var s: int = int(_meta["smooth_cell"]) / int(_meta["pixel_cell"])
	body.offset = -Vector2(_meta["pivot"][0], _meta["pivot"][1]) * s
	_clip_first.clear()
	_clip_count.clear()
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
	_knock = dir * SliceFeel.v("knock")
	_stagger = maxf(_stagger, SliceFeel.v("stagger"))
	SliceFx.sound("hit_body", global_position)
	SliceFx.body_hit(global_position, dir, 1.0)
	if hp <= 0:
		_die(dir, SliceFeel.v("kill_throw"))
		SliceFx.freeze(SliceFeel.v("kill_freeze"))
		return
	if state == State.AIM:
		_aim_damage += dmg
		if _aim_damage < FLINCH_DAMAGE:
			return
		_spoil_aim()
	elif state == State.WAKE:
		state = State.MOVE
	_play_once("hit", 0.3)

## A blow landed up close: it throws the guard (`throw` is how much of the full
## distance; a clean cut barely moves him), and always spoils its aim.
func struck(dmg: int, dir: Vector2, throw := 1.0) -> void:
	if state == State.DEAD:
		return
	hp -= dmg
	_flash = 0.12
	SliceFx.body_hit(global_position, dir, 2.0)
	if hp <= 0:
		_die(dir, SliceFeel.v("strike_throw") * throw)
		return
	_knock = dir * SliceFeel.v("strike_throw") * throw
	_thrown = true
	_stagger = maxf(_stagger, SliceFeel.v("strike_stagger"))
	if state == State.AIM:
		_spoil_aim()
	state = State.MOVE
	_play_once("hit", 0.4)

func _spoil_aim() -> void:
	state = State.MOVE
	_shot_in = _rng.randf_range(shot_gap.x, shot_gap.y)

## The part of the screen the figure covers, for aiming at what you point at.
func body_rect() -> Rect2:
	return Rect2(global_position + Vector2(-BODY_SIZE.x / 2.0, -BODY_SIZE.y + 10.0), BODY_SIZE)

## Off-screen guards may move but not shoot.
func on_screen() -> bool:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	return view.has_point(global_position + GUN)

## Knocked into a wall, crate or railing: it hurts again and rocks the prop.
func _slam(body: Object, normal: Vector2) -> void:
	var dir := _knock.normalized()
	_knock = Vector2.ZERO
	_thrown = false
	if SliceFeel.v("strike_kick") <= 0.0:
		return
	SliceFx.sound("slam", global_position)
	SliceFx.kick(dir * SliceFeel.v("strike_kick") * 0.6)
	SliceFx.dust(global_position, normal, 4.0)
	if body is StaticBody2D and body.get_parent() is SliceRoom:
		body.get_parent().jolt_prop(body, dir, 9.0)
	if state == State.DEAD:
		return
	hp -= int(SliceFeel.v("slam_damage"))
	_flash = 0.12
	_stagger = maxf(_stagger, SliceFeel.v("strike_stagger"))
	if hp <= 0:
		_die(dir, 0.0)

## The fall is baked on its own sheet: lying down doesn't fit the usual cell.
func _use_fall_sheet() -> void:
	if body == null or not FileAccess.file_exists(FALL_DIR + "sheet_meta.json"):
		return
	_load_sheet(FALL_DIR)

## Which death fits a blow along `dir` on a figure facing `facing`. Hit from
## behind he drops on his face. From the front he goes over backwards, or, if
## `crumple`, folds up on the spot.
static func fall_clip(facing: Vector2, dir: Vector2, crumple: bool) -> String:
	if facing.dot(dir) > 0.0:
		return "fall_forward"
	return "fall_fold" if crumple else "fall_back"

## The way to turn him so that the fall carries on along the blow.
static func fall_face(id: String, dir: Vector2) -> Vector2:
	return dir if id == "fall_forward" else -dir

func _die(dir: Vector2, throw: float) -> void:
	state = State.DEAD
	_use_fall_sheet()
	$Hurtbox.collision_layer = 0
	collision_layer = 0
	collision_mask = LAYER_WORLD | LAYER_LOW        # a thrown body stops at walls
	velocity = Vector2.ZERO
	# A blow throws him over; only a shot, or a slam that ends it, folds him up.
	var fall := fall_clip(face, dir, throw < SliceFeel.v("strike_throw") and _rng.randf() < 0.4)
	face = fall_face(fall, dir)
	_play_once(fall, 99.0)
	_knock = dir * throw
	_thrown = throw > 0.0
	if SliceFeel.v("corpses") > 0.0:
		died.emit(self)
		return                           # the body stays where it lands
	died.emit(self)
	var tw := create_tween()
	tw.tween_interval(1.6)   # let the fall play
	tw.tween_property(self, ^"modulate", Color(0.3, 0.3, 0.3, 0.0), 0.6)
	tw.tween_callback(queue_free)

func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	if state == State.DEAD:
		_animate(delta)
		_fly(delta)
		if not _landed and _anim_t >= DOWN_FRAME:
			_landed = true
			SliceFx.sound("fall", global_position)
			SliceFx.dust(global_position, _knock.normalized(), 3.0)
			queue_redraw()
		return
	if target == null or not is_instance_valid(target):
		return
	var to := target.global_position - global_position
	var dist := to.length()
	_sees = _line_clear(global_position, target.global_position)
	_stagger = maxf(0.0, _stagger - delta)
	if _stagger > 0.0 and state == State.MOVE:
		velocity = Vector2.ZERO
		_fly(delta)
		_animate(delta)
		queue_redraw()
		return
	match state:
		State.WAKE:
			velocity = Vector2.ZERO
			face = to.normalized()
			if _t >= WAKE_TIME:
				state = State.MOVE
		State.MOVE:
			_move(delta, to, dist)
			_shot_in -= delta
			if _shot_in <= 0.0 and _sees and dist < range_max * 1.4 and on_screen():
				state = State.AIM
				_t = 0.0
				_aim_damage = 0
				aim_dir = to.normalized()
		State.AIM:
			velocity = velocity.move_toward(Vector2.ZERO, 2000.0 * delta)
			# track slowly, so a sidestep during the telegraph still dodges
			aim_dir = aim_dir.slerp(to.normalized(), minf(1.0, 4.0 * delta))
			face = aim_dir
			_laser_end = _ray_end(global_position, global_position + aim_dir * 1600.0)
			if not on_screen():
				_spoil_aim()
			elif _t >= AIM_TIME:
				SliceBullet.fire(self, global_position, aim_dir, shot_speed, "enemy")
				SliceFx.sound("guard_shot", global_position)
				SliceFx.muzzle(global_position, aim_dir, Color("ff7a5a"))
				_play_once("fire", 0.3)
				shots += 1
				_shot_in = _rng.randf_range(shot_gap.x, shot_gap.y)
				state = State.MOVE
	_fly(delta)
	_animate(delta)
	queue_redraw()

## Moves the guard by its own velocity plus whatever knocked it, which fades.
func _fly(delta: float) -> void:
	var own := velocity
	velocity += _knock
	if velocity == Vector2.ZERO:
		return
	move_and_slide()
	velocity = own
	if _thrown and _knock.length() > SLAM_SPEED:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_collider() is StaticBody2D and c.get_normal().dot(_knock.normalized()) < -0.5:
				_slam(c.get_collider(), c.get_normal())
				break
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_DRAG * delta)
	if _knock == Vector2.ZERO:
		_thrown = false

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
	body.frame = facing8() * _per_facing + int(_clip_first.get(_clip, _clip_first.get("idle", 0))) + i
	body.self_modulate = Color(4, 4, 4) if _flash > 0.0 and (state != State.DEAD or SliceFeel.v("corpses") > 0.0) else tint

func _draw() -> void:
	if state == State.DEAD:
		if _landed and SliceFeel.v("corpses") > 0.0:
			draw_set_transform(Vector2(0, -8), 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 84.0, Color(0, 0, 0, 0.3))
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
