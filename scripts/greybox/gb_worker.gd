class_name GbWorker
extends SliceEnemy

## Non-combat staff (placeholder: the security guard sprite, tinted).
## WORK: walk a loop of work spots, pausing at each.
## PANIC: on seeing the runner or hearing a shot, run for the room's nearest
## alarm panel; reaching it raises the floor alert. With no panel, flee.
## COWER: after the alarm (or when cornered), stay put.

enum Job { WORK, PANIC, COWER }

const SEE_RANGE := 700.0
const SEE_CONE := 0.5            # cos of the half-angle: ~60 degrees either side of facing
const NEAR := 220.0              # this close, they notice you whatever way they face
const NOTICE_TIME := 0.6         # stare before running, so a quick runner can still act
const WORK_SPEED := 110.0
const RUN_SPEED := 300.0

var room: GbRoom
var label := "WORKER"
var spots: Array = []
var job: Job = Job.WORK
var raised := false
var _spot := 0
var _pause := 0.0
var _seen_shots := -1
var _goal := Vector2.ZERO
var _notice := 0.0

func _ready() -> void:
	super._ready()
	remove_from_group("enemy")
	add_to_group("worker")
	max_hp = 2
	hp = 2
	tint = Color(1.0, 0.92, 0.45)        # hi-vis stand-in until the worker model exists
	_pause = _rng.randf_range(0.0, 1.5)
	state = State.MOVE

func alarmed() -> bool:
	return job != Job.WORK

## Start running for the alarm (tests and gunfire call this too).
func panic() -> void:
	if job != Job.WORK or state == State.DEAD:
		return
	job = Job.PANIC
	_goal = _nearest_alarm()

func _nearest_alarm() -> Vector2:
	var best := Vector2.INF
	for p in room.points("alarm"):
		var at: Vector2 = room.origin() + p.p + Vector2(0, 70)
		if best == Vector2.INF or at.distance_to(global_position) < best.distance_to(global_position):
			best = at
	return best

func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	if state == State.DEAD:
		_animate(delta)
		return
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player")
	var main := get_tree().get_first_node_in_group("gb_main")
	if job == Job.WORK and target and main and main.room == room:
		var shots: int = target.shots
		if _seen_shots >= 0 and shots > _seen_shots:
			panic()
		_seen_shots = shots
		var to: Vector2 = target.global_position - global_position
		var in_view := to.length() < NEAR or (to.length() < SEE_RANGE and face.dot(to.normalized()) > SEE_CONE)
		if in_view and _line_clear(global_position, target.global_position):
			_notice += delta
			face = to.normalized()
			if _notice >= NOTICE_TIME:
				panic()
		else:
			_notice = maxf(0.0, _notice - delta)
	var want := Vector2.ZERO
	match job:
		Job.WORK:
			if _notice > 0.0:
				pass                     # stopped, staring at the runner
			elif spots.size() > 0:
				var goal: Vector2 = spots[_spot]
				if global_position.distance_to(goal + room.origin()) < 16.0:
					_pause -= delta
					if _pause <= 0.0:
						_spot = (_spot + 1) % spots.size()
						_pause = _rng.randf_range(1.5, 3.5)
				else:
					want = (goal + room.origin() - global_position).normalized() * WORK_SPEED
		Job.PANIC:
			if _goal == Vector2.INF:
				var away: Vector2 = global_position - target.global_position
				want = away.normalized() * RUN_SPEED
				if _t > 0.0 and _rng.randf() < delta * 0.5:
					job = Job.COWER
			elif global_position.distance_to(_goal) < 40.0:
				job = Job.COWER
				raised = true
				if main:
					main.raise_alarm("%s hit the alarm in %s" % [label.capitalize(), room.title()])
			else:
				want = (_goal - global_position).normalized() * RUN_SPEED
		Job.COWER:
			want = Vector2.ZERO
	if get_slide_collision_count() > 0 and want != Vector2.ZERO:
		want = (want.normalized() + get_slide_collision(0).get_normal() * 0.9).normalized() * want.length()
	velocity = velocity.move_toward(want, 1600.0 * delta)
	if velocity.length() > 20.0 and _notice <= 0.0:
		face = velocity.normalized()
	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, 2400.0 * delta)
	move_and_slide()
	velocity -= _knock
	_animate(delta)
	queue_redraw()

func hit(dmg: int, dir: Vector2) -> void:
	super.hit(dmg, dir)
	if state != State.DEAD:
		panic()

func _draw() -> void:
	if state == State.DEAD:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	var c := Color(1.0, 0.9, 0.4) if job == Job.WORK else Color(1.0, 0.35, 0.3)
	if job == Job.WORK and _notice > 0.0:
		c = Color(1.0, 0.6, 0.2)
	var t := (label + " ?" if _notice > 0.0 else label) if job == Job.WORK else ("!! " + label if job == Job.PANIC else label + " (cowering)")
	GbRoomFloor.label(self, Rect2(-150, -235, 300, 24), t, c, 18)
