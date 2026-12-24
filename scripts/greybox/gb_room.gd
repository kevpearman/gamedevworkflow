class_name GbRoom
extends Node2D

## One greybox room of any size (GbFloor). Builds collision from the room's
## blocks, cuts door gaps where the floor links say, and draws everything as
## labelled placeholder shapes. Isaac-style locking as in the slice: a combat
## room shuts its doors on entry until its guards are down or it's hacked.

const WALL := 60.0
const WALL_TOP := 230.0     # back wall drawn as a tall face (3/4 view)

const LAYER_WORLD := 1
const LAYER_LOW := 8

var id: String
var data: Dictionary
var size: Vector2
var locked := false
var cleared := true
var visited := false
var spawned := false
var enemies: Array[SliceEnemy] = []
var workers: Array = []
## Doors: {side, a, b (room-local span along the wall), to, sealed, t}
var doors: Array = []
var _shutters := []         # parallel to doors: StaticBody2D
var floor_layer: GbRoomFloor

func _init(room_id: String = "", d: Dictionary = {}) -> void:
	id = room_id
	data = d
	size = d.get("size", Vector2(1920, 1080))
	position = d.get("origin", Vector2.ZERO)
	cleared = d.get("kind", "") != "combat"

func origin() -> Vector2:
	return position

func rect() -> Rect2:
	return Rect2(position, size)

func title() -> String:
	return data.get("title", id)

## Gap rect (room-local) of a door.
func door_rect(d: Dictionary) -> Rect2:
	match d.side:
		"north": return Rect2(d.a, 0, d.b - d.a, WALL_TOP)
		"south": return Rect2(d.a, size.y - WALL, d.b - d.a, WALL)
		"west": return Rect2(0, d.a, WALL, d.b - d.a)
		_: return Rect2(size.x - WALL, d.a, WALL, d.b - d.a)

## Floor area the player can stand on.
func inner() -> Rect2:
	return Rect2(WALL, WALL_TOP, size.x - 2 * WALL, size.y - WALL_TOP - WALL)

func _ready() -> void:
	y_sort_enabled = true
	floor_layer = GbRoomFloor.new(self)
	add_child(floor_layer)
	for r: Rect2 in border_pieces():
		_body(r, LAYER_WORLD)
	for b in data.get("blocks", []):
		match b.k:
			"solid", "glass", "fence":
				_body(b.r, LAYER_WORLD)
				add_child(GbBlock.new(b))
			"low", "conv":
				_body(b.r, LAYER_LOW)
				if b.k == "low":
					add_child(GbBlock.new(b))
			"pit":
				add_child(Pit.new(Rect2(b.r.position + position, b.r.size)))
			"upper":
				var u := GbUpper.new(b)
				add_child(u)
	for d in doors:
		_shutters.append(_body(door_rect(d), 0))
	_apply_shutters()

## The four outer walls, split around door gaps.
func border_pieces() -> Array:
	var out := []
	var walls := {
		"north": Rect2(0, 0, size.x, WALL_TOP), "south": Rect2(0, size.y - WALL, size.x, WALL),
		"west": Rect2(0, 0, WALL, size.y), "east": Rect2(size.x - WALL, 0, WALL, size.y),
	}
	for side in walls:
		var w: Rect2 = walls[side]
		var gaps := []
		for d in doors:
			if d.side == side:
				gaps.append(door_rect(d))
		var horiz: bool = side == "north" or side == "south"
		gaps.sort_custom(func(p: Rect2, q: Rect2) -> bool:
			return (p.position.x < q.position.x) if horiz else (p.position.y < q.position.y))
		var cur := w.position.x if horiz else w.position.y
		var stop := w.end.x if horiz else w.end.y
		for g: Rect2 in gaps:
			var g0 := g.position.x if horiz else g.position.y
			var g1 := g.end.x if horiz else g.end.y
			if g0 > cur:
				out.append(Rect2(cur, w.position.y, g0 - cur, w.size.y) if horiz else Rect2(w.position.x, cur, w.size.x, g0 - cur))
			cur = g1
		if stop > cur:
			out.append(Rect2(cur, w.position.y, stop - cur, w.size.y) if horiz else Rect2(w.position.x, cur, w.size.x, stop - cur))
	return out

func _body(r: Rect2, layer: int) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	b.position = r.get_center()
	var s := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = r.size
	s.shape = rs
	b.add_child(s)
	add_child(b)
	return b

func points(kind: String) -> Array:
	var out := []
	for p in data.get("points", []):
		if p.k == kind:
			out.append(p)
	return out

func spawn_workers() -> void:
	for w in data.get("workers", []):
		var k := GbWorker.new()
		k.room = self
		k.label = w.t
		k.spots = w.spots
		k.move_clip = w.get("move", "walk")
		k.work_clip = w.get("work", "idle")
		k.position = w.spots[0]
		workers.append(k)
		add_child(k)

# --- locking -------------------------------------------------------------------

func lock() -> void:
	if cleared:
		return
	locked = true
	spawn_enemies()
	_apply_shutters()

func spawn_enemies() -> void:
	if spawned:
		return
	spawned = true
	for p: Vector2 in data.get("enemies", []):
		var g := SliceEnemy.new()
		g.position = p
		g.died.connect(_on_enemy_died)
		enemies.append(g)
		add_child(g)

func enemies_left() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive():
			n += 1
	return n

func _on_enemy_died(_e: SliceEnemy) -> void:
	if enemies_left() == 0 and not cleared:
		unlock()

func unlock() -> void:
	cleared = true
	locked = false
	_apply_shutters()

func door_shut(i: int) -> bool:
	return locked or doors[i].get("sealed", false)

func _apply_shutters() -> void:
	for i in _shutters.size():
		_shutters[i].collision_layer = LAYER_WORLD if door_shut(i) else 0
	if floor_layer:
		floor_layer.queue_redraw()
