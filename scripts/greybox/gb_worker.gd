class_name GbWorker
extends SliceEnemy

## Non-combat staff: Kev's Tripo dock worker, baked with Mixamo work clips
## (art/characters/dock_worker/SOURCE.md). Each worker has a clip it walks
## with (walk or carry) and one it plays at a work spot (tablet, rummage,
## smoke, lean, wipe or idle), set per worker in GbFloor.
## WORK: walk a loop of work spots, pausing at each.
## PANIC: on seeing the runner or hearing a shot, run for the room's nearest
## alarm panel; reaching it raises the floor alert. With no panel, flee.
## COWER: after the alarm (or when cornered), stay put.

enum Job { WORK, PANIC, COWER }

const SEE_RANGE := 700.0
const SEE_CONE := 0.5            # cos of the half-angle: ~60 degrees either side of facing
const NEAR := 220.0              # this close, they notice you whatever way they face
const NOTICE_TIME := 0.6         # stare before running, so a quick runner can still act
const WORK_SPEED := 140.0
const RUN_SPEED := 330.0
const SHEET := "res://art/characters/dock_worker_topdown/"
const FALLS := "res://art/characters/dock_worker_fall_topdown/"

## Clip -> [frames per second, ground speed in px/s it was made at] (SOURCE.md).
const RATE := {
	"idle": [0.5, 0.0], "walk": [7.7, 168.0], "carry": [7.7, 168.0],
	"tablet": [0.5, 0.0], "rummage": [2.0, 0.0], "smoke": [0.8, 0.0],
	"wipe": [4.0, 0.0], "lean": [0.6, 0.0], "startle": [7.0, 0.0],
	"run": [14.5, 455.0], "alarm": [5.0, 0.0], "hide": [9.0, 0.0], "hit": [8.0, 0.0],
	"fall_back": [9.0, 0.0], "fall_fold": [8.0, 0.0], "fall_forward": [9.0, 0.0],
}
const ONCE := ["wipe", "startle", "alarm", "hide", "hit", "fall_back", "fall_fold", "fall_forward"]

var room: GbRoom
var label := "WORKER"
var spots: Array = []
var move_clip := "walk"
var work_clip := "idle"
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
	_pause = _rng.randf_range(0.0, 1.5)
	state = State.MOVE

func _build_sprite() -> void:
	if not FileAccess.file_exists(SHEET + "sheet_meta.json"):
		super._build_sprite()             # guard stand-in if the bake is missing
		return
	tint = Color.WHITE
	body = Sprite2D.new()
	body.centered = false
	body.scale = Vector2.ONE * 0.75
	add_child(body)
	_load_sheet(SHEET)
	# Held from the start: loading the falls at the moment of death stalls.
	_fall_textures = SliceEnemy.sheet_textures(FALLS)

func _use_fall_sheet() -> void:
	if body != null and FileAccess.file_exists(FALLS + "sheet_meta.json"):
		_load_sheet(FALLS)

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
	if state == State.DEAD:
		super._physics_process(delta)     # the fall, the throw, the landing
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player")
	var main := get_tree().get_first_node_in_group("gb_main")
	var was := job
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
				_play_once("alarm", 0.7)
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
	if was == Job.WORK and job == Job.PANIC:
		_play_once("startle", 0.45)       # the jump, then the run
	_fly(delta)
	_animate(delta)
	queue_redraw()

## Which clip fits what the worker is doing now.
func _pick_clip() -> String:
	var v := velocity.length()
	match job:
		Job.WORK:
			if _notice > 0.0:
				return "startle"
			return move_clip if v > 20.0 else work_clip
		Job.PANIC:
			return "run" if v > 20.0 else "startle"
	return "hide"

func _animate(delta: float) -> void:
	if body == null:
		return
	_clip_hold -= delta
	var want := _clip if _clip_hold > 0.0 else _pick_clip()
	if not has_clip(want):
		want = "idle"
	if want != _clip:
		_clip = want
		_anim_t = 0.0
	var rate: Array = RATE.get(_clip, [5.0, 0.0])
	var k := 1.0
	if float(rate[1]) > 0.0:
		k = maxf(velocity.length() / float(rate[1]), 0.5)
	_anim_t += delta * float(rate[0]) * k
	var n: int = _clip_count.get(_clip, 1)
	var i := clampi(int(_anim_t), 0, n - 1) if _clip in ONCE else posmod(int(floor(_anim_t)), n)
	body.frame = facing8() * _per_facing + int(_clip_first.get(_clip, 0)) + i
	body.self_modulate = Color(4, 4, 4) if _flash > 0.0 and state != State.DEAD else tint

func hit(dmg: int, dir: Vector2) -> void:
	super.hit(dmg, dir)
	if state != State.DEAD:
		panic()

func _draw() -> void:
	if state == State.DEAD:
		super._draw()
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	var c := Color(1.0, 0.9, 0.4) if job == Job.WORK else Color(1.0, 0.35, 0.3)
	if job == Job.WORK and _notice > 0.0:
		c = Color(1.0, 0.6, 0.2)
	var t := (label + " ?" if _notice > 0.0 else label) if job == Job.WORK else ("!! " + label if job == Job.PANIC else label + " (cowering)")
	GbRoomFloor.label(self, Rect2(-150, -235, 300, 24), t, c, 18)
