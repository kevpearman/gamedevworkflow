class_name SliceReticle
extends Node2D

## The crosshair. It sits on the mouse, or a fixed way out along the right
## stick, opens up for a moment with each shot, and marks each hit with four
## slanted ticks, bigger for a kill. On a gamepad with the right
## stick at rest there's no aim to show, so it hides.

const PAD_REACH := 420.0
const COLOR := Color(1.0, 0.86, 0.6, 0.95)

var player: SlicePlayer
static var it: SliceReticle
var _open := 0.0
var _mark := 0.0              # > 0 while the hit marks show
var _killed := false
var _seen := 0

func _init(p: SlicePlayer = null) -> void:
	player = p

func _enter_tree() -> void:
	it = self
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

## One of the player's shots landed.
static func hit(killed: bool) -> void:
	if it != null:
		it._mark = 1.0
		it._killed = killed

func _exit_tree() -> void:
	if it == self:
		it = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	visible = player.state != SlicePlayer.State.DEAD and (player._has_aim or not player._pad)
	if player._pad:
		position = player.get_global_transform_with_canvas() * (Vector2(0, -SliceBullet.GUN_H) + player.aim * PAD_REACH)
	else:
		position = get_viewport().get_mouse_position()
	if player.shots != _seen:
		_seen = player.shots
		_open = 1.0
	_open *= exp(-14.0 * delta)
	_mark = maxf(0.0, _mark - delta / (0.28 if _killed else 0.14))
	queue_redraw()

func _draw() -> void:
	var gap := 9.0 + 9.0 * _open
	for pass_ in 2:                    # a dark edge first, so it reads on anything
		var c := Color(0, 0, 0, 0.6) if pass_ == 0 else COLOR
		var w := 6.0 if pass_ == 0 else 2.5
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2.0)
			draw_line(d * (gap - (1.0 if pass_ == 0 else 0.0)), d * (gap + 11.0 + (1.0 if pass_ == 0 else 0.0)), c, w)
		if _mark > 0.0:
			var far := 34.0 if _killed else 25.0
			var tint := Color(0, 0, 0, 0.6 * _mark) if pass_ == 0 else Color(1.0, 1.0, 1.0, _mark)
			for i in 4:
				var d := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
				draw_line(d * 14.0, d * far, tint, w + 0.5)
		draw_circle(Vector2.ZERO, 3.5 if pass_ == 0 else 2.0, c)
