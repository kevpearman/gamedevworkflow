extends Node

## Plays a scripted fight as the samurai, to film. Not a test. Run it like
## feel_demo.gd: ... --write-movie out.avi --fixed-fps 30 res://tests/samurai_demo.tscn

var main: Node2D
var p: SlicePlayer

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func press(action: StringName) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func guard(pos: Vector2) -> SliceEnemy:
	var g := SliceEnemy.new()
	g.position = pos
	main.rooms["storage"].add_child(g)
	g.modulate.a = 1.0
	g._shot_in = 999.0
	g.speed = 0.0
	return g

func cuts(g: SliceEnemy, n: int) -> void:
	for i in n:
		p.aim_override = g.global_position - p.global_position
		await press(&"strike")
		await frames(22)

func _ready() -> void:
	seed(7)
	SliceKit.current = 1
	main = load("res://scenes/slice/slice.tscn").instantiate()
	add_child(main)
	await frames(2)
	p = main.player
	var room: SliceRoom = main.rooms["storage"]
	room.data.enemies = []
	var o := room.origin()
	main.room = room
	main.cam.position = o + SliceRoom.SIZE / 2.0
	p.global_position = o + Vector2(300, 640)
	p.aim_override = Vector2.RIGHT
	var a := guard(Vector2(640, 480))
	var b := guard(Vector2(800, 640))
	var c := guard(Vector2(1080, 660))
	var d := guard(Vector2(1420, 920))
	await frames(45)
	Input.action_press(&"move_down")            # run and stop
	await frames(24)
	Input.action_release(&"move_down")
	await frames(20)
	Input.action_press(&"move_up")
	await frames(28)
	Input.action_release(&"move_up")
	await frames(12)
	p.global_position = o + Vector2(460, 560)
	a.hp = 8                                    # takes all three cuts
	await cuts(a, 3)
	await frames(50)
	p.global_position = o + Vector2(620, 650)
	p.start_dash(Vector2.RIGHT)                 # the dash cut, through two
	await frames(4)
	await press(&"strike")
	await frames(70)
	p.global_position = o + Vector2(700, 920)
	await frames(20)
	d.state = SliceEnemy.State.MOVE             # one shot, cut out of the air
	d._shot_in = 0.0
	p.aim_override = d.global_position - p.global_position
	for i in 200:
		await frames(1)
		p.aim_override = d.global_position - p.global_position
		var near := get_tree().get_nodes_in_group("bullet").filter(func(s: SliceBullet) -> bool:
			return s.global_position.distance_to(p.global_position) < 130.0 and s.shooter == d)
		if not near.is_empty():
			await press(&"strike")
			break
	await frames(90)
	var e := guard(Vector2(1150, 920))           # and the pistol
	await frames(10)
	for i in 80:
		p.aim_override = p.aim_at(e.body_rect().get_center())
		p.fire()
		await frames(1)
	await frames(40)
	get_tree().quit()
