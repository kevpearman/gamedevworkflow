class_name SlicePlayer
extends CharacterBody2D

## Top-down (3/4 view) player for the roguelite slice.
## Eight-way movement with acceleration, aim follows the mouse or right stick,
## and a dash that crosses pits and low barriers. Units are 1080p pixels; the
## character is drawn ~190 px tall to match the baked-sprite target.
##
## Which body it is (work-frame or samurai), with its sheets and its blows, comes
## from SliceKit. The sheets are baked at 8 facings from Kev's Tripo models by
## bake/sprite/player_topdown.json and samurai_topdown.json. With SliceKit.live
## the same models are drawn in 3D every frame instead (SliceModel).
## If a bake is missing, a placeholder is drawn in code instead.

signal fell
signal dashed
signal hurt(hp: int)
signal died

enum State { FREE, DASH, FALL, DEAD, STRIKE }

const LAYER_WORLD := 1
const LAYER_LOW := 8          # physics layer 4: railings, low cover
const LAYER_ENEMY := 16       # physics layer 5
const BUFFER := 0.2           # seconds an early dash or strike press is remembered
const TURN := 18.0             # radians a second he turns when walking
const TURN_FAST := 40.0       # and to shoot or strike: half a turn in 0.08 s
const ON_TARGET := 0.2        # a shot waits until he's turned this close to the aim
const PAD_PULL := 0.12        # radians: a stick aim this close to an enemy snaps to it

## speed, accel, friction and shot_speed come from SliceFeel.
var speed := 560.0
var accel := 4200.0
var friction := 5200.0
@export var dash_speed := 1700.0
@export var dash_time := 0.18          # 1700 * 0.18 = 306 px
@export var dash_cooldown := 0.45
@export var fall_time := 0.4
@export var pit_grace := 14.0          # feet must be this far inside a pit to fall
@export var sprite_sheet := "sheet_smooth_grade50.png"
## Clip -> [frames per second, ground speed in px/s it was authored at]. Moving
## clips play faster with the player, so the feet never slide. Speeds are the
## Mixamo root motion (1 m is about 105 px). A body's own clips override these.
const CLIP_RATE := {
	"idle": [1.3, 0.0], "run": [10.9, 305.0], "strafer": [12.0, 333.0], "strafel": [15.0, 284.0],
	"fire": [11.0, 0.0], "hit": [8.0, 0.0],
	"fall_back": [9.0, 0.0], "fall_fold": [8.0, 0.0], "fall_forward": [9.0, 0.0],
}
## Seconds each short move shows for. They only dress what the body is already
## doing: firing, striking or being hit cuts them off, and none delays a press.
const RISE_TIME := 0.2                 # out of the roll, back on his feet
const START_TIME := 0.1                # pushing off from standing
const SETTLE_TIME := 0.24              # weight rocking back after a stop
@export var max_hp := 5
@export var fire_gap := 0.16           # seconds between shots
@export var shot_spread := 0.05        # radians, either side
@export var hurt_invuln := 0.6         # seconds of mercy after a hit
@export var strike_step := 157.0       # steps in up to 1.5 m towards an enemy

var kit: Dictionary = SliceKit.body()
var rounds := 0                    # left in the sidearm, for bodies that count them
var sprite_scale := 1.0

var body: Sprite2D                 # the sheet, lit by 2D lights
var glow: Sprite2D                 # his cyan lights, which shine in the dark
var clip := "idle"
var _per_facing := 0               # frames per facing, padding included
var _clip_first := {}
var _clip_count := {}
var _anim_t := 0.0                 # frames into the clip
## The fall sheet's textures, loaded up front and held. Loading them at the
## moment of death stalled the game for several frames, right on the kill.
var _fall_textures: Array[Texture2D] = []

var state: State = State.FREE
var aim := Vector2.RIGHT
## Tests (and later AI-driven demos) set this to bypass mouse/stick aim.
var aim_override := Vector2.ZERO
## Direction the body faces. A gun body faces the aim all the time, so it always
## shoots the way it's turned. Others face the way they walk, the aim when
## standing, and turn to the aim to act (face_aim()). On a gamepad with the
## right stick at rest there is no aim, so everyone faces the way they walk.
var face := Vector2.RIGHT
var look := 0.0               # the angle he's turned to so far, on his way to `face`
var _aim_hold := 0.0
var _has_aim := true          # a mouse or right stick says where to aim
var _pad := false             # the last thing touched was a gamepad
var _fire_wanted := 0.0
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
var shot_speed := 1500.0
var strikes := 0
var _dash_wanted := 0.0       # counts down from BUFFER after a press
var _strike_wanted := 0.0
var _strike_t := 0.0
var _strike_left := 0.0       # until the next strike is allowed
var _strike_dir := Vector2.RIGHT
var _step_left := 0.0         # px of the step-in still to go
var _struck := false          # this strike has made contact
var _blow := {}               # the SliceKit blow being struck
var _chain := 0               # which blow in the row comes next
var _chain_left := 0.0        # seconds until the row starts over
var _parry_left := 0.0        # > 0: a shot from the front is sent back
var _parry_pose := 0.0
var _dash_from := Vector2.ZERO
var _dash_blow := false       # strike was pressed during this dash
var _slow := 0.0              # > 0 while firing: feet planted
var _recoil := Vector2.ZERO   # how far the drawn body is rocked back
var _squash := 0.0
var _was_moving := false
var _hurt_pose := 0.0        # seconds left of the flinch
var _last_step := -1
var _rise := 0.0
var _start := 0.0
var _settle := 0.0
var _death_clip := "fall_back"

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
	rounds = kit["rounds"]
	apply_feel()
	_build_sprite()

func apply_feel() -> void:
	speed = SliceFeel.v("speed")
	accel = SliceFeel.v("accel")
	friction = SliceFeel.v("friction")
	shot_speed = SliceFeel.v("shot_speed")

## Presses are caught here as well as in the physics step, so one made while
## the game is frozen for a hit isn't lost.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > SliceInput.STICK_DEADZONE):
		_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		_pad = false
	if event.is_action_pressed(&"fire"):
		_fire_wanted = BUFFER
	if event.is_action_pressed(&"dash"):
		_dash_wanted = BUFFER
	elif event.is_action_pressed(&"strike"):
		_strike_wanted = BUFFER

## Changes into the body SliceKit has selected. Health carries over.
func change_body() -> void:
	kit = SliceKit.body()
	rounds = kit["rounds"]
	_chain = 0
	clip = "idle"
	_anim_t = 0.0
	if body != null:
		body.queue_free()
		body = null
		glow = null
	_build_sprite()

func _build_sprite() -> void:
	if SliceKit.live:
		var model := SliceModel.new(kit)
		sprite_scale = 1.0 / SliceModel.DENSITY
		body = model
		glow = model.glow
		body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF    # it moves every frame by itself
		body.scale = Vector2.ONE * sprite_scale
		add_child(body)
		_live_pose(0.0)
		return
	if not FileAccess.file_exists(kit["sheet"] + "sheet_meta.json"):
		return
	sprite_scale = kit["scale"]
	body = Sprite2D.new()
	body.centered = false
	body.scale = Vector2.ONE * sprite_scale
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(body)
	glow = Sprite2D.new()              # a child, so it leans and squashes with him
	glow.centered = false
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.self_modulate = Color(1.8, 1.8, 1.8)
	body.add_child(glow)
	_load_sheet(kit["sheet"])
	_fall_textures = SliceEnemy.sheet_textures(kit["fall"])

## [frames per second, authored ground speed] of a clip on this body.
func _rate(id: String) -> Array:
	return kit["rates"].get(id, CLIP_RATE.get(id, [0.0, 0.0]))

func _load_sheet(dir: String) -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "sheet_meta.json"))
	var ct := CanvasTexture.new()
	ct.diffuse_texture = load(dir + sprite_sheet)
	ct.normal_texture = load(dir + meta["files"]["smooth_normal"])
	body.texture = ct
	body.frame = 0                    # sheets differ in size: keep it in range
	body.hframes = int(meta["columns"])
	body.vframes = int(meta["directions"]) * int(meta["sheet_rows"])
	_per_facing = body.hframes * int(meta["sheet_rows"])
	body.offset = -Vector2(meta["pivot"][0], meta["pivot"][1]) * (int(meta["smooth_cell"]) / int(meta["pixel_cell"]))
	glow.visible = meta["files"].has("smooth_glow")
	if glow.visible:
		glow.texture = load(dir + meta["files"]["smooth_glow"])
		glow.frame = 0
		glow.hframes = body.hframes
		glow.vframes = body.vframes
		glow.scale = Vector2.ONE * 2.0      # baked at half size
		glow.offset = body.offset / 2.0
	_clip_first.clear()
	_clip_count.clear()
	for a in meta["animations"]:
		_clip_first[String(a["id"])] = int(a["first"])
		_clip_count[String(a["id"])] = int(a["count"])

## Picks the clip for what the body is doing and steps it.
func _animate(delta: float) -> void:
	if body == null or body is SliceModel:
		return
	var v := velocity.length()
	var id := "idle"
	var fixed := -1                   # composed poses: the frame to show
	match state:
		State.DEAD:
			id = _death_clip
		State.STRIKE:
			id = "parry" if _parry_pose > 0.0 else String(_blow["clip"])
			fixed = 0 if _parry_pose > 0.12 else (1 if _parry_pose > 0.0 else _strike_frame())
		State.DASH:
			id = "dash"
			fixed = _through(_dash_left, dash_time, id)
		_:
			if _hurt_pose > 0.0:
				id = "hit"
			elif _rise > 0.0 and _slow <= 0.0:
				id = "rise"
				fixed = _through(_rise, RISE_TIME, id)
			elif v > 20.0 and not _was_moving:
				id = "skid"
				fixed = 0 if v > speed * 0.5 else 1
				_settle = SETTLE_TIME
			elif v > 20.0:
				# Screen y is down, so a positive cross product is his right.
				var side := face.cross(velocity / v)
				id = "run" if absf(side) < 0.6 else ("strafer" if side > 0.0 else "strafel")
				if _start > 0.0 and _clip_count.has("start") and id == "run" and face.dot(velocity) > 0.0:
					id = "start"
					fixed = _through(_start, START_TIME, id)
			elif _slow > 0.0:
				id = "fire"
			elif _settle > 0.0:
				id = "settle"
				fixed = _through(_settle, SETTLE_TIME, id)
	if id != clip:
		# keep the stride when switching between moving clips
		if _rate(id)[1] == 0.0 or _rate(clip)[1] == 0.0:
			_anim_t = 0.0
			_last_step = -1
		clip = id
	var n: int = _clip_count[id]
	var i := fixed
	if fixed < 0:
		var rate := _rate(id)
		var k := 1.0
		if rate[1] > 0.0:
			k = v / float(rate[1])
			if face.dot(velocity) < -0.3 * v:
				k = -k                # backing off: run the cycle in reverse
		_anim_t += delta * float(rate[0]) * k
		i = mini(int(_anim_t), n - 1) if id == "hit" or state == State.DEAD else posmod(floori(_anim_t), n)
	body.frame = facing8() * _per_facing + int(_clip_first[id]) + i
	glow.frame = body.frame

## The 3D body: what it's doing, in real clip time, every drawn frame. The legs
## follow the way he moves while the chest and weapon stay on the aim.
var _live_t := 0.0            # seconds the current move has been showing
var _stride := 0.0            # seconds into the running clip
var _aiming := 0.0            # 0 to 1: weapon up

func _live_pose(delta: float) -> void:
	var model := body as SliceModel
	var v := velocity.length()
	var id := "idle"
	var fade := 0.14
	var legs := 0.0
	match state:
		State.DEAD:
			id = _death_clip
			fade = 0.08
		State.STRIKE:
			id = "parry" if _parry_pose > 0.0 else String(_blow["clip"])
			fade = 0.05
		State.DASH:
			id = "dash"
			fade = 0.05
		_:
			if _rise > 0.0 and _aim_hold <= 0.0:
				id = "rise"
				fade = 0.06
			elif v > 30.0:
				# which way the legs run, against the way he's turned
				var way := wrapf(model.floor_angle(velocity.angle()) - model.floor_angle(look), -PI, PI)
				var side := absf(way)
				id = "run"
				if side > 2.1:
					legs = wrapf(way + PI, -PI, PI)
				elif side > 1.05:
					id = "strafer" if way > 0.0 else "strafel"
					legs = way - signf(way) * PI / 2.0
				else:
					legs = way
				_stride += delta * v / float(_rate(id)[1]) * (-1.0 if side > 2.1 else 1.0)
				_anim_t = fposmod(_stride / model.length(id), 1.0) * 8.0       # for the footsteps
	if id != clip:
		if _rate(id)[1] == 0.0 or _rate(clip)[1] == 0.0:
			_last_step = -1
			_stride = 0.0
		clip = id
		_live_t = 0.0
	_live_t += delta
	var t := _live_t
	match state:
		State.DEAD:
			t = model.moment(id, _live_t / 0.65)
		State.STRIKE:
			if id == "parry":
				t = model.moment(id, _live_t / 0.1)
			else:
				# contact is shown exactly when it happens
				var windup: float = _blow["windup"]
				_live_t = maxf(_live_t, windup) if _struck else minf(_live_t, windup * 0.95)
				var c := windup / float(_blow["time"])
				t = model.moment(id, _live_t / float(_blow["time"]),
					[0.0, c * 0.4, c, lerpf(c, 1.0, 0.17), lerpf(c, 1.0, 0.54), 1.0])
		State.DASH:
			t = model.moment(id, _live_t / dash_time)
		_:
			if id == "rise":
				t = model.moment(id, _live_t / RISE_TIME)
			elif id != "idle":
				t = _stride
	var free := state == State.FREE
	var ready: bool = _aim_hold > 0.0 or (kit["faces_aim"] and _rise <= 0.0)
	_aiming = move_toward(_aiming, 1.0 if free and ready else 0.0, delta / (0.04 if _aim_hold > 0.0 else 0.15))
	var upper := "fire"
	var upper_t := model.fire_time(1.0 - _fire_left / fire_gap)
	var weight := _aiming if free else 0.0
	var aims := weight
	if _hurt_pose > 0.0 and free:
		upper = "hit"
		upper_t = model.moment("hit", 1.0 - _hurt_pose / 0.2)
		weight = maxf(weight, minf(1.0, _hurt_pose / 0.08))
	if free and ready and _has_aim:
		# Straight from the mouse on every drawn frame, not from the last physics step.
		_update_aim()
		model.yaw = rotate_toward(model.yaw, aim.angle(), TURN_FAST * delta) if delta > 0.0 else aim.angle()
	else:
		model.yaw = lerp_angle(model.yaw, look, 1.0 - exp(-60.0 * delta)) if delta > 0.0 else look
	model.legs = lerp_angle(model.legs, legs, 1.0 - exp(-14.0 * delta))
	model.pose(id, t, fade, delta, upper, upper_t, weight, aims)

## The frame of a composed clip when `left` of its `total` seconds remain.
func _through(left: float, total: float, id: String) -> int:
	var n: int = _clip_count[id]
	return clampi(int((1.0 - left / total) * n), 0, n - 1)

## Wound back until contact, then the swing, the follow-through and recovery.
func _strike_frame() -> int:
	var windup: float = _blow["windup"]
	if not _struck:
		return 0 if _strike_t < windup * 0.4 else 1
	var through := (_strike_t - windup) / (float(_blow["time"]) - windup)
	return 2 if through < 0.17 else (3 if through < 0.54 else (4 if through < 0.83 else 5))

func _process(delta: float) -> void:
	if body is SliceModel:
		_live_pose(delta)
	_weigh_body(delta)
	_footsteps()

## The drawn body leans into its movement, rocks back from a shot and
## squashes on landing. The collision shape never moves.
func _weigh_body(delta: float) -> void:
	if body == null:
		return
	_recoil *= exp(-18.0 * delta)
	_squash *= exp(-12.0 * delta)
	var lean := velocity.x / maxf(speed, 1.0)
	if state == State.FREE and not _was_moving:
		lean *= -1.5                      # braking: weight back on the heels
	lean = clampf(lean, -2.0, 2.0) * SliceFeel.v("lean")
	body.rotation = lerp_angle(body.rotation, lean, 1.0 - exp(-20.0 * delta))
	body.position = _recoil
	body.scale = Vector2(1.0 + _squash * 0.6, 1.0 - _squash) * sprite_scale

## A foot lands every fourth frame of the eight-frame moving clips.
func _footsteps() -> void:
	if body == null or state != State.FREE or float(_rate(clip)[1]) == 0.0:
		return
	var i := posmod(floori(_anim_t), 8)
	if i == _last_step or i % 4 != 2:
		return
	_last_step = i
	SliceFx.sound("step", global_position, -9.0)
	SliceFx.dust(global_position, -velocity.normalized(), 1.0)

func can_dash() -> bool:
	return (state == State.FREE or state == State.STRIKE) and _cooldown_left <= 0.0

func move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")

func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_strike_left = maxf(0.0, _strike_left - delta)
	_slow = maxf(0.0, _slow - delta)
	_hurt_pose = maxf(0.0, _hurt_pose - delta)
	_rise = maxf(0.0, _rise - delta)
	_start = maxf(0.0, _start - delta)
	_settle = maxf(0.0, _settle - delta)
	_parry_left = maxf(0.0, _parry_left - delta)
	_parry_pose = maxf(0.0, _parry_pose - delta)
	if state != State.STRIKE:
		_chain_left = maxf(0.0, _chain_left - delta)
	_update_aim()
	_aim_hold = maxf(0.0, _aim_hold - delta)
	_update_face()
	var quick: bool = state != State.FREE or _aim_hold > 0.0 or (kit["faces_aim"] and _has_aim)
	look = rotate_toward(look, face.angle(), (TURN_FAST if quick else TURN) * delta)
	_take_presses(delta)
	match state:
		State.FREE:
			_free(delta)
		State.STRIKE:
			_strike(delta)
		State.DASH:
			_dash(delta)
		State.FALL, State.DEAD:
			velocity = Vector2.ZERO
	_fire_left = maxf(0.0, _fire_left - delta)
	_invuln = maxf(0.0, _invuln - delta)
	if state == State.FREE and (_fire_wanted > 0.0 or Input.is_action_pressed(&"fire")):
		face_aim(0.5)
		if absf(angle_difference(look, aim.angle())) < ON_TARGET and _fire_left <= 0.0:
			_fire_wanted = 0.0
			fire()
	_fire_wanted = maxf(0.0, _fire_wanted - delta)
	if body != null:
		var blink := _invuln > 0.0 and int(_invuln * 20.0) % 2 == 0
		body.self_modulate = Color(3, 1.2, 1.2) if _invuln > hurt_invuln - 0.08 else (Color(Color.WHITE * 0.45, 0.45) if blink and body is SliceModel else Color(1, 1, 1, 0.45) if blink else Color.WHITE)
	if _trail.size() > 0 and state != State.DASH:
		_trail.pop_front()
	_animate(delta)
	queue_redraw()

## Starts a buffered dash or strike as soon as it's allowed. Dash wins.
func _take_presses(delta: float) -> void:
	if Input.is_action_just_pressed(&"dash"):
		_dash_wanted = BUFFER
	if Input.is_action_just_pressed(&"strike"):
		_strike_wanted = BUFFER
	if _dash_wanted > 0.0 and can_dash():
		var dir := move_input()
		start_dash(dir if dir.length() > 0.2 else aim)
	elif _strike_wanted > 0.0 and state == State.FREE and _strike_left <= 0.0:
		start_strike()
	elif _strike_wanted > 0.0 and state == State.DASH and kit.has("dash_blow"):
		_dash_blow = true
		_strike_wanted = 0.0
	_dash_wanted = maxf(0.0, _dash_wanted - delta)
	_strike_wanted = maxf(0.0, _strike_wanted - delta)

func _free(delta: float) -> void:
	var dir := move_input()
	var top := speed * (SliceFeel.v("fire_move") if _slow > 0.0 else 1.0)
	var moving := dir.length() > 0.01
	if _was_moving and not moving and velocity.length() > speed * 0.7:
		SliceFx.sound("skid", global_position, -4.0)
		SliceFx.dust(global_position, velocity.normalized(), 2.0)
	if moving and not _was_moving and velocity.length() < 60.0:
		_start = START_TIME
	_was_moving = moving
	if moving:
		_settle = 0.0
		if velocity.dot(_dash_dir) < 0.0:
			_rise = 0.0                   # already heading back the other way
		velocity = velocity.move_toward(dir.limit_length(1.0) * top, accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
	if _over_pit(pit_grace):
		_start_fall()
	elif not _over_pit(-40.0):
		last_safe = global_position

## Fires one shot along the aim if the gun is ready. Returns the bullet.
func fire() -> SliceBullet:
	if state != State.FREE or _fire_left > 0.0:
		return null
	_fire_left = fire_gap
	if kit["rounds"] > 0:
		if rounds == 0:
			_fire_left = 0.3
			SliceFx.sound("empty", global_position)
			return null
		rounds -= 1
	face_aim(0.5)
	look = aim.angle()
	shots += 1
	var dir := aim.rotated(randf_range(-shot_spread, shot_spread))
	_slow = fire_gap + 0.06
	_recoil = -aim * SliceFeel.v("recoil")
	SliceFx.sound("shot", global_position)
	var tip: Vector2 = body.muzzle() if body is SliceModel else Vector2.ZERO
	SliceFx.muzzle(global_position, aim, Color("ffc27a"), tip)
	SliceFx.kick(-aim * SliceFeel.v("shot_kick"))
	var b := SliceBullet.fire(self, global_position, dir, shot_speed, "player")
	if tip != Vector2.ZERO:
		b.leave_from(tip)
	return b

# --- strike ------------------------------------------------------------------

## The nearest living enemy within `reach` px and `spread` radians of `dir`.
func _enemy_towards(dir: Vector2, reach: float, spread: float) -> SliceEnemy:
	var best: SliceEnemy = null
	var best_d := reach
	for e: SliceEnemy in get_tree().get_nodes_in_group("enemy"):
		var to := e.global_position - global_position
		if e.alive() and to.length() < best_d and absf(dir.angle_to(to)) < spread and _reachable(e):
			best = e
			best_d = to.length()
	return best

func _reachable(e: SliceEnemy) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, e.global_position, LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

## One blow along the aim. It steps in towards an enemy that's just too far,
## winds up for a blink, and lands on everyone in front. A body with several
## blows works through them in a row as long as you keep striking.
func start_strike() -> void:
	if state != State.FREE or _strike_left > 0.0:
		return
	if _chain_left <= 0.0:
		_chain = 0
	_begin_blow(kit["blows"][_chain], aim)
	_chain = (_chain + 1) % kit["blows"].size()
	_step_left = 30.0
	var reach: float = _blow["reach"]
	var e := _enemy_towards(aim, strike_step + reach, PI / 3.0)
	if e != null:
		var to := e.global_position - global_position
		_strike_dir = to.normalized()
		_step_left = clampf(to.length() - reach * 0.65, 0.0, strike_step)

func _begin_blow(blow: Dictionary, dir: Vector2) -> void:
	state = State.STRIKE
	_blow = blow
	strikes += 1
	_strike_wanted = 0.0
	_strike_t = 0.0
	_strike_left = blow["gap"]
	_chain_left = SliceKit.CHAIN
	_parry_left = kit["parry"]
	_struck = false
	_strike_dir = dir
	_step_left = 0.0
	SliceFx.sound(blow["swing"], global_position)

func _strike(delta: float) -> void:
	_strike_t += delta
	if not _struck:
		velocity = _strike_dir * minf(dash_speed, _step_left / delta)
		_step_left = maxf(0.0, _step_left - velocity.length() * delta)
		if move_and_slide():
			_step_left = 0.0              # blocked: swing from here
		if _strike_t >= float(_blow["windup"]) and _step_left <= 0.0:
			_struck = true
			_strike_t = _blow["windup"]
			_land_strike()
	else:
		# He can drift with the stick through a blow, so it never nails him down.
		velocity = velocity.move_toward(move_input() * speed * 0.35, 1600.0 * delta)
		move_and_slide()
	if not _struck:
		return
	var may_leave := _strike_left <= 0.0 and (_strike_wanted > 0.0 or move_input().length() > 0.2 or Input.is_action_pressed(&"fire"))
	if _strike_t >= float(_blow["time"]) or may_leave:
		state = State.FREE

## Is this enemy caught by the blow? One out of a dash also catches everyone
## along the way it came.
func _in_blow(e: SliceEnemy) -> bool:
	var to := e.global_position - global_position
	var hit := to.length() <= float(_blow["reach"]) and absf(_strike_dir.angle_to(to)) <= float(_blow["arc"])
	if not hit and _blow == kit.get("dash_blow"):
		var near := Geometry2D.get_closest_point_to_segment(e.global_position, _dash_from, global_position)
		hit = near.distance_to(e.global_position) < 90.0
	return hit and _reachable(e)

func _land_strike() -> void:
	velocity = _strike_dir * 260.0        # the body carries on a step
	var blade := int(_blow["sweep"])
	if blade == 0:
		SliceFx.swing(global_position, _strike_dir)
	else:
		SliceFx.slash(global_position, _strike_dir, blade, _blow["reach"], _blow["arc"])
	var hits := 0
	var killed := false
	for e: SliceEnemy in get_tree().get_nodes_in_group("enemy"):
		if not e.alive() or not _in_blow(e):
			continue
		if blade != 0:
			SliceFx.cut(e.global_position, _strike_dir.rotated(0.5 * blade))
		e.struck(_blow["damage"], _strike_dir, _blow["throw"])
		hits += 1
		if not e.alive():
			killed = true
			rounds = mini(rounds + int(kit.get("kill_loads", 0)), kit["rounds"])
	var jolt := SliceFeel.v("strike_kick") * maxf(0.5, _blow["throw"])
	if killed:
		_cooldown_left = 0.0              # a kill up close readies the dash
	if hits > 0:
		_recoil = _strike_dir * jolt
		SliceFx.sound(_blow["land"], global_position)
		SliceFx.kick(_strike_dir * jolt)
		SliceFx.shake(jolt * 0.5)
		SliceFx.freeze(SliceFeel.v("strike_freeze") * float(_blow["freeze"]) * (1.25 if killed else 1.0))
		return
	# Nobody there: a wall or prop still answers.
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + _strike_dir * float(_blow["reach"]) * 0.8, LAYER_WORLD | LAYER_LOW)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		SliceFx.impact(hit.position, _strike_dir, hit.normal, hit.collider.get_meta("surface", "concrete"), false)
		SliceFx.kick(_strike_dir * jolt * 0.4)
		if hit.collider.get_parent() is SliceRoom:
			hit.collider.get_parent().jolt_prop(hit.collider, _strike_dir, 4.0)

## A shot arriving along `dir` just after a press, from the side the blade is
## on, is cut out of the air. The bullet asks this and turns itself round.
func parries(dir: Vector2) -> bool:
	if state != State.STRIKE or _parry_left <= 0.0 or absf(_strike_dir.angle_to(-dir)) > SliceKit.PARRY_ARC:
		return false
	_parry_pose = 0.2
	_strike_dir = -dir
	_recoil = dir * SliceFeel.v("recoil")
	SliceFx.parry(global_position, -dir)
	SliceFx.freeze(SliceFeel.v("strike_freeze") * 0.8)
	return true

## Bullets pass through while dashing (dash i-frames) and after death.
func dodges() -> bool:
	return state == State.DASH or state == State.DEAD

func hit(dmg: int, dir: Vector2) -> void:
	if dodges() or _invuln > 0.0:
		return
	hp = maxi(0, hp - dmg)
	_invuln = hurt_invuln
	_hurt_pose = 0.2
	var jolt := SliceFeel.v("hurt_kick")
	_recoil = dir * jolt
	SliceFx.sound("hurt", global_position)
	SliceFx.kick(dir * jolt)
	SliceFx.shake(jolt * 0.6)
	SliceFx.freeze(SliceFeel.v("hurt_freeze"))
	hurt.emit(hp)
	if hp == 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		_trail.clear()
		_death_clip = SliceEnemy.fall_clip(face, dir, randf() < 0.5)
		face = SliceEnemy.fall_face(_death_clip, dir)
		if body is Sprite2D and not body is SliceModel and FileAccess.file_exists(kit["fall"] + "sheet_meta.json"):
			_load_sheet(kit["fall"])
			_animate(0.0)
		died.emit()
		create_tween().tween_property(self, ^"modulate", Color(0.55, 0.55, 0.6), 0.8)

func start_dash(dir: Vector2) -> void:
	if not can_dash():
		return
	state = State.DASH
	_dash_dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	_dash_left = dash_time
	_dash_from = global_position
	_dash_blow = false
	collision_mask = LAYER_WORLD          # skim over railings and low cover
	_trail.clear()
	_dash_wanted = 0.0
	SliceFx.sound("dash", global_position)
	SliceFx.dust(global_position, -_dash_dir, 4.0)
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
		_rise = RISE_TIME
		velocity = _dash_dir * speed      # carry momentum out of the dash
		collision_mask = LAYER_WORLD | LAYER_LOW | LAYER_ENEMY
		_resolve_low_overlap()
		if _over_pit(pit_grace):
			_start_fall()
			return
		_squash = SliceFeel.v("squash")
		SliceFx.sound("land", global_position, -2.0)
		SliceFx.dust(global_position, _dash_dir, 4.0)
		SliceFx.kick(Vector2(0, -SliceFeel.v("dash_drop")))      # the view dips
		if _dash_blow:
			_begin_blow(kit["dash_blow"], _dash_dir)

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
		reset_physics_interpolation()
		scale = Vector2.ONE
		state = State.FREE)

func _update_aim() -> void:
	_has_aim = true
	if aim_override != Vector2.ZERO:
		aim = aim_override.normalized()
		return
	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down") \
		if InputMap.has_action(&"aim_left") else Vector2.ZERO
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if pad.length() > SliceInput.STICK_DEADZONE:
		aim = _pulled(pad.normalized())
	elif stick.length() > 0.0:
		aim = _pulled(stick.normalized())
	elif _pad:
		_has_aim = false
		aim = face                        # right stick at rest: he shoots and strikes the way he faces
	elif is_inside_tree() and get_viewport() != null:
		aim = aim_at(get_global_mouse_position())

## The aim for pointing at `point` on screen. Shots travel along the floor
## while the figures stand up from it, so pointing anywhere on an enemy, head
## to boots, aims at the enemy itself. Elsewhere it's the floor below `point`,
## so the tracer, drawn at gun height, passes through `point`.
func aim_at(point: Vector2) -> Vector2:
	var to := point - global_position - Vector2(0, -SliceBullet.GUN_H)
	var nearest := INF
	for e: SliceEnemy in get_tree().get_nodes_in_group("enemy"):
		var r := e.body_rect()
		var d := point.distance_to(r.get_center())
		if e.alive() and r.has_point(point) and d < nearest:
			nearest = d
			to = e.global_position - global_position
	return to.normalized() if to.length() > 8.0 else aim

## A stick can't point as finely as a mouse, so it snaps to a close enemy.
func _pulled(dir: Vector2) -> Vector2:
	var e := _enemy_towards(dir, 1400.0, PAD_PULL)
	return (e.global_position - global_position).normalized() if e != null else dir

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
	elif state == State.STRIKE:
		face = _strike_dir
	elif _has_aim and (_aim_hold > 0.0 or (kit["faces_aim"] and state == State.FREE and _rise <= 0.0)):
		face = aim
	elif _rise > 0.0 and state == State.FREE:
		face = _dash_dir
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
		var a := float(i + 1) / float(_trail.size() + 1) * 0.3
		if body == null:
			draw_circle(_trail[i] - global_position + Vector2(0, -95), 34.0, Color(C_VISOR, a))
		elif i % 2 == 0 and body is SliceModel:
			var pic: Texture2D = body.picture
			draw_texture_rect(pic, Rect2(_trail[i] - global_position + body.offset * sprite_scale, pic.get_size() * sprite_scale),
				false, Color(C_VISOR * 2.5, a))
		elif i % 2 == 0:                # after-images of the body
			var tex: Texture2D = (body.texture as CanvasTexture).diffuse_texture
			var size := tex.get_size() / Vector2(body.hframes, body.vframes)
			draw_texture_rect_region(tex,
				Rect2(_trail[i] - global_position + body.offset * sprite_scale, size * sprite_scale),
				Rect2(Vector2(body.frame_coords) * size, size), Color(C_VISOR * 2.5, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 40.0, C_SHADOW)
	draw_set_transform(Vector2.ZERO)
	if body != null:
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
