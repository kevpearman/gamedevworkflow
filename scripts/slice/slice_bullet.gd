class_name SliceBullet
extends Node2D

## A bullet on the floor plane. It moves with a raycast each physics step, so
## fast shots never tunnel through thin walls. Walls and low cover stop it.
## A target that has hit(damage, dir) takes the damage, and one whose
## dodges() returns true (a dashing player) lets it pass.
## `pos` is the shooter's own position, so a target or wall touching the gun
## still counts. It is drawn GUN_H px up the screen (gun height) as an additive tracer.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_LOW := 8
const LAYER_ENEMY := 16
const GUN_H := 110.0
const SETTLE := 300.0
const SPARK_TIME := 0.14
const MUZZLE := 70.0               # the tracer shows from here on, clear of the shooter

var velocity := Vector2.ZERO
var damage := 1
var mask := LAYER_WORLD | LAYER_LOW
var life := 1.6
var color := Color(3.2, 2.4, 1.0)
var exclude: Array[RID] = []
var shooter: Node2D
var hit_what: Object = null       # what stopped it (tests read this)
var _spark := -1.0                # >= 0 once it has hit something
var _tail := 0.0
var _flown := 0.0
var _skew := Vector2.ZERO          # from its true path to the barrel it left, gone after SETTLE px

## Adds a bullet to the bullet layer (or `parent_hint`'s parent) and returns it.
static func fire(from: Node2D, pos: Vector2, dir: Vector2, speed: float, team: String, dmg: int = 1) -> SliceBullet:
	var b := SliceBullet.new()
	b.velocity = dir.normalized() * speed
	b.damage = dmg
	b.shooter = from
	if team == "player":
		b.mask = LAYER_WORLD | LAYER_LOW | LAYER_ENEMY
	else:
		b.mask = LAYER_WORLD | LAYER_LOW | LAYER_PLAYER
		b.color = Color(3.4, 0.6, 0.5)
	if from is CollisionObject2D:
		b.exclude.append(from.get_rid())
	var layer := from.get_tree().get_first_node_in_group("bullet_layer")
	(layer if layer else from.get_parent()).add_child(b)
	b.global_position = pos
	b.reset_physics_interpolation()
	return b

## The tracer starts at the end of the barrel (`tip`, from the shooter's feet)
## and slides onto the bullet's true path.
func leave_from(tip: Vector2) -> void:
	_skew = tip - (velocity.normalized() * MUZZLE + Vector2(0, -GUN_H))

func _ready() -> void:
	add_to_group("bullet")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func _physics_process(delta: float) -> void:
	if _spark >= 0.0:
		_spark += delta
		queue_redraw()
		if _spark > SPARK_TIME:
			queue_free()
		return
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var step := velocity * delta
	var space := get_world_2d().direct_space_state
	for attempt in 4:
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + step, mask, exclude)
		q.collide_with_areas = true
		q.hit_from_inside = true       # point blank: the gun is already inside the target
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var c: Object = hit.collider
		if c is Area2D:
			c = c.get_parent()             # a hurtbox stands in for its owner
		if c.has_method("dodges") and c.dodges():
			exclude.append(hit.rid)       # pass through a dashing body
			continue
		global_position = hit.position
		if c.has_method("parries") and c.parries(velocity.normalized()):
			_send_back(hit.rid)
			return
		hit_what = c
		var dir := velocity.normalized()
		if c.has_method("hit"):
			c.hit(damage, dir)
			if c is SliceEnemy and shooter is SlicePlayer:
				SliceReticle.hit(not c.alive())
		elif c is StaticBody2D:
			SliceFx.impact(global_position, dir, hit.normal, c.get_meta("surface", "concrete"))
			if c.get_parent() is SliceRoom:
				c.get_parent().jolt_prop(c, dir, 1.5)
		_spark = 0.0
		queue_redraw()
		return
	global_position += step
	_flown += step.length()
	# faster shots leave a longer streak
	_tail = minf(maxf(0.0, _flown - MUZZLE), velocity.length() * 0.047)
	queue_redraw()

## Cut out of the air: it flies back at whoever fired it, faster and harder.
func _send_back(by: RID) -> void:
	var back := -velocity.normalized()
	if is_instance_valid(shooter):
		back = (shooter.global_position - global_position).normalized()
	velocity = back * velocity.length() * SliceKit.PARRY_SPEED
	damage = SliceKit.PARRY_DAMAGE
	mask = LAYER_WORLD | LAYER_LOW | LAYER_ENEMY
	color = Color(1.4, 3.2, 3.4)
	exclude = [by]
	life = 1.6
	_flown = 0.0

func _draw() -> void:
	var up := Vector2(0, -GUN_H)
	if _spark >= 0.0:
		var k := 1.0 - _spark / SPARK_TIME
		draw_circle(up, 6.0 + 18.0 * (1.0 - k), Color(color, 0.5 * k))
		for i in 6:
			var a := velocity.angle() + PI + (i - 2.5) * 0.45
			draw_line(up, up + Vector2.from_angle(a) * (10.0 + 30.0 * (1.0 - k)), Color(color, k), 2.0)
		return
	if _flown < MUZZLE:
		return
	var back := -velocity.normalized() * _tail
	var tail := up + back + _skew * clampf(1.0 - (_flown - _tail - MUZZLE) / SETTLE, 0.0, 1.0)
	up += _skew * clampf(1.0 - (_flown - MUZZLE) / SETTLE, 0.0, 1.0)
	draw_line(tail, up, Color(color, 0.35), 7.0)
	draw_line(up.lerp(tail, 0.6), up, color, 3.0)
	draw_circle(up, 4.0, Color(color.r, color.g, color.b, 1.0))
	# faint mark on the floor so height reads
	draw_circle(Vector2.ZERO, 3.0, Color(color, 0.15))
