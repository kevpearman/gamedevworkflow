class_name Walker
extends CharacterBody2D

## No jump. No gravity. The player is locked to a floor line and moves on one
## axis, exactly like a fixed-camera RE character. Vertical movement happens
## only via stairs, and depth movement only via doors — both scripted.

enum State { FREE, STAIRS, DOOR_IN, DOOR_OUT, LOCKED }

const SPEED := 60.0
## Ground speed the baked walk cycle was animated at, in game pixels per second
## at the sprite's in-game scale. Measured from the Tripo courier's walk: the
## planted foot travels ~154 px/s in the 288 px bake, x0.1825 = ~28.
const WALK_CLIP_SPEED := 28.0
const ACCEL := 900.0
const FRICTION := 1200.0

var state: State = State.FREE
var facing := 1

@onready var _body: Node2D = $Body
@onready var _face: Node2D = $Body/Face
@onready var _sprite: AnimatedSprite2D = $Body/Sprite
var _away := false

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	if state != State.FREE:
		velocity = Vector2.ZERO
		if not _away and _sprite.animation == &"walk":
			_sprite.play(&"idle")
		return

	var dir := Input.get_axis("move_left", "move_right")
	if absf(dir) > 0.01:
		velocity.x = move_toward(velocity.x, dir * SPEED, ACCEL * delta)
		facing = int(signf(dir))
		_body.scale.x = facing
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	velocity.y = 0.0
	move_and_slide()

	# The sprite carries its own walk cycle, so no procedural bob. Its playback
	# speed follows the actual speed so the planted foot doesn't slide.
	var moving := absf(velocity.x) > 4.0
	_sprite.play(&"walk" if moving else &"idle")
	_sprite.speed_scale = absf(velocity.x) / WALK_CLIP_SPEED if moving else 1.0

## Turning away from camera is the whole depth trick: hide the face, shrink,
## drift up toward the vanishing point.
func face_away(away: bool) -> void:
	_face.visible = not away
	_away = away
	_sprite.speed_scale = 1.0
	_sprite.play(&"away" if away else &"idle")

func enter_door(door_pos: Vector2) -> Tween:
	state = State.DOOR_IN
	velocity = Vector2.ZERO
	face_away(true)
	_body.scale.x = 1
	var tw := create_tween().set_parallel()
	tw.tween_property(self, ^"global_position", door_pos + Vector2(0, -18), 0.55) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, ^"scale", Vector2(0.42, 0.42), 0.55) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return tw

func exit_door(spawn_pos: Vector2) -> Tween:
	state = State.DOOR_OUT
	global_position = spawn_pos + Vector2(0, -18)
	scale = Vector2(0.42, 0.42)
	face_away(true)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, ^"global_position", spawn_pos, 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, ^"scale", Vector2.ONE, 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		face_away(false)
		state = State.FREE)
	return tw

func climb(to_pos: Vector2, duration: float) -> Tween:
	state = State.STAIRS
	velocity = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(self, ^"global_position", to_pos, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: state = State.FREE)
	return tw
