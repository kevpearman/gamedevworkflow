class_name SliceFx
extends Node2D

## Everything the world does back when you act: camera kicks, freezes, sound,
## muzzle light, sparks, smoke, dust, and the mess left on the floor.
## Gameplay code calls the static functions; without an SliceFx in the scene
## they do nothing. How strong each effect is comes from SliceFeel.

const SFX_DIR := "res://assets/sfx/"
const VOICES := 24
const MAX_LITTER := 400
const MAX_HOLES := 60
const FREEZE_SCALE := 0.05
const FLASH_TIME := 0.05

static var it: SliceFx

var cam: Camera2D
var _kick := Vector2.ZERO
var _shake := 0.0
var _frozen := 0                  # physics ticks left of a freeze
var _last_tick := 0
var _sounds := {}                 # name -> Array[AudioStream], its variations
var _voices: Array[AudioStreamPlayer2D] = []
var _voice := 0
var _litter := Litter.new()       # casings and chips at rest
var _loose := Loose.new()         # casings and chips in the air
var _air := Puffs.new()           # dust and smoke
var _glow := Sparks.new()         # sparks, muzzle stars, strike arcs
var _holes: Array[Node2D] = []
var _dot: GradientTexture2D

func _init(camera: Camera2D = null) -> void:
	cam = camera

func _enter_tree() -> void:
	it = self

func _exit_tree() -> void:
	if it == self:
		it = null
	Engine.time_scale = 1.0       # never leave the game frozen

func _ready() -> void:
	y_sort_enabled = true         # bullet holes sort with the props they're on
	_dot = _soft_dot()
	_air.dot = _dot
	_glow.dot = _dot
	_loose.landed.connect(_litter.drop)
	_litter.z_index = -7          # on the floor, under props and people
	_loose.z_index = 4
	_air.z_index = 5
	_glow.z_index = 6
	for layer: Node2D in [_litter, _loose, _air, _glow]:
		add_child(layer)
	for i in VOICES:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = &"SFX"
		voice.max_distance = 4000.0
		voice.attenuation = 0.6
		voice.panning_strength = 0.6
		add_child(voice)
		_voices.append(voice)
	_load_sounds()
	_last_tick = Time.get_ticks_usec()

func _load_sounds() -> void:
	for f in ResourceLoader.list_directory(SFX_DIR):
		if not f.ends_with(".wav"):
			continue
		var parts := f.get_basename().rsplit("_", true, 1)
		var id := parts[0] if parts.size() == 2 and parts[1].is_valid_int() else f.get_basename()
		if not _sounds.has(id):
			_sounds[id] = []
		_sounds[id].append(load(SFX_DIR + f))

static func _soft_dot() -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.45))
	tex.gradient = g
	return tex

## Runs on the wall clock, so the camera still jolts while the game is frozen.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := minf((now - _last_tick) / 1e6, 0.1)
	_last_tick = now
	_kick *= exp(-16.0 * dt)
	_shake *= exp(-11.0 * dt)
	if cam != null:
		var jitter := Vector2.from_angle(randf() * TAU) * _shake
		cam.offset = (_kick + jitter) * SliceFeel.shake_amount

## Physics ticks keep their real rate while time is slowed, so they time a freeze.
func _physics_process(_delta: float) -> void:
	if _frozen > 0:
		_frozen -= 1
		if _frozen == 0:
			Engine.time_scale = 1.0

# --- camera and time -----------------------------------------------------------

## Pushes the camera by `offset` px; it springs back in about a tenth of a second.
static func kick(offset: Vector2) -> void:
	if it != null:
		it._kick = (it._kick + offset).limit_length(18.0)

static func shake(px: float) -> void:
	if it != null:
		it._shake = maxf(it._shake, px)

## Holds the whole game still for a moment. Presses made meanwhile are kept
## (SlicePlayer buffers them).
static func freeze(seconds: float) -> void:
	if it == null or seconds <= 0.0:
		return
	it._frozen = maxi(it._frozen, ceili(seconds * Engine.physics_ticks_per_second))
	Engine.time_scale = FREEZE_SCALE

# --- sound ---------------------------------------------------------------------

static func sound(id: String, pos: Vector2, db := 0.0) -> void:
	if it == null or SliceFeel.v("sound") <= 0.0 or not it._sounds.has(id):
		return
	var voice := it._voices[it._voice]
	it._voice = (it._voice + 1) % VOICES
	voice.stream = (it._sounds[id] as Array).pick_random()
	voice.global_position = pos
	voice.volume_db = db
	voice.pitch_scale = SliceFeel.v("pitch") * randf_range(0.95, 1.05)
	voice.play()

# --- shooting ------------------------------------------------------------------

## A shot leaving a gun at floor position `pos`: one bright frame that lights
## the room, a star at the muzzle, a wisp of smoke and a casing. `barrel` is
## where the gun ends as drawn, from the feet, if that's known.
static func muzzle(pos: Vector2, dir: Vector2, color: Color, barrel := Vector2.ZERO) -> void:
	var energy := SliceFeel.v("flash")
	if it == null or energy <= 0.0:
		return
	var at := pos + dir * 76.0
	var tip := at + Vector2(0, -SliceBullet.GUN_H) if barrel == Vector2.ZERO else pos + barrel
	if SliceFeel.flash_amount > 0.0:
		var light := PointLight2D.new()
		light.texture = it._dot
		light.texture_scale = 11.0                   # reaches ~700 px
		light.color = color
		light.energy = energy * SliceFeel.flash_amount
		light.height = 90.0
		it.add_child(light)
		light.global_position = at
		it.create_tween().tween_callback(light.queue_free).set_delay(FLASH_TIME)
		it._glow.star(tip, dir, color, FLASH_TIME)
	it._air.puff(tip, dir * 60.0 + Vector2(0, -25), 1.3, Vector2(16, 60), Color(0.75, 0.75, 0.8, 0.22))
	var side := dir.orthogonal() * (1.0 if dir.x < 0.0 else -1.0)
	it._loose.toss(pos + dir * 20.0, side * randf_range(90, 170) - dir * randf_range(0, 50),
		SliceBullet.GUN_H, randf_range(140, 240), Vector2(9, 3), Color("c9a14a"), "casing")

## A bullet stopped by scenery. `surface` is "metal" or "concrete".
static func impact(pos: Vector2, dir: Vector2, normal: Vector2, surface: String, hole := true) -> void:
	if it == null or SliceFeel.v("marks") <= 0.0:
		return
	sound("hit_" + surface, pos, -4.0)
	var at := pos + Vector2(0, -SliceBullet.GUN_H)
	var out := normal if normal != Vector2.ZERO else -dir
	var metal := surface == "metal"
	it._glow.burst(at, out, 9 if metal else 4, 520.0 if metal else 300.0, Color(3.0, 2.0, 0.9))
	it._air.puff(at, out * 50.0, 0.9, Vector2(14, 70), Color(0.55, 0.55, 0.58, 0.3 if metal else 0.5))
	for i in 3 if metal else 6:
		it._loose.toss(pos + out * 4.0, out.rotated(randf_range(-1.0, 1.0)) * randf_range(60, 260),
			SliceBullet.GUN_H, randf_range(-40, 160), Vector2.ONE * randf_range(3, 6),
			Color("4a4c55") if metal else Color("5a5853"), "")
	if hole and normal.y > 0.5:       # only faces turned to the camera show a hole
		it._hole(pos)

func _hole(pos: Vector2) -> void:
	var h := Hole.new()
	add_child(h)
	h.global_position = pos + Vector2(0, 2)       # just in front of the prop
	_holes.append(h)
	if _holes.size() > MAX_HOLES:
		_holes.pop_front().queue_free()

## Something solid meeting a body: sparks and armour chips along `dir`.
static func body_hit(pos: Vector2, dir: Vector2, power: float) -> void:
	if it == null or SliceFeel.v("marks") <= 0.0:
		return
	var at := pos + Vector2(0, -SliceBullet.GUN_H - 10.0)
	it._glow.burst(at, dir, int(6 * power), 420.0 * power, Color(2.6, 1.8, 1.0))
	it._air.puff(at, dir * 80.0, 0.5, Vector2(20, 60) * power, Color(0.4, 0.38, 0.4, 0.35))
	for i in int(3 * power):
		it._loose.toss(pos, dir.rotated(randf_range(-0.7, 0.7)) * randf_range(120, 380) * power,
			SliceBullet.GUN_H, randf_range(60, 220), Vector2.ONE * randf_range(4, 7), Color("2c2f38"), "")

# --- moving and hitting --------------------------------------------------------

## Dust off the floor, drifting along `dir`. `amount` 1 is a footstep.
static func dust(pos: Vector2, dir: Vector2, amount: float) -> void:
	var k := SliceFeel.v("dust") * amount
	if it == null or k <= 0.0:
		return
	for i in maxi(1, int(round(k * 1.5))):
		it._air.puff(pos + Vector2(randf_range(-14, 14), randf_range(-6, 4)),
			dir.rotated(randf_range(-0.6, 0.6)) * randf_range(30, 90) * sqrt(amount) + Vector2(0, -12),
			randf_range(0.35, 0.65), Vector2(12, 34 + 14 * sqrt(k)), Color(0.6, 0.58, 0.56, 0.22))

## The sweep of a strike, drawn in every preset so you can see where it went.
static func swing(pos: Vector2, dir: Vector2) -> void:
	if it != null:
		it._glow.arc(pos + Vector2(0, -85), dir)

## A blade's sweep: a thin bright crescent across `dir`, `way` 1 or -1.
static func slash(pos: Vector2, dir: Vector2, way: int, reach: float, arc: float) -> void:
	if it != null:
		it._glow.crescent(pos + Vector2(0, -85), dir, way, reach, arc)

## The line a blade leaves through a body: there, still, then gone.
static func cut(pos: Vector2, dir: Vector2) -> void:
	if it != null:
		it._glow.line(pos + Vector2(0, -SliceBullet.GUN_H + 10.0), dir)

## A shot met by a blade.
static func parry(pos: Vector2, dir: Vector2) -> void:
	if it == null:
		return
	sound("parry", pos)
	kick(-dir * SliceFeel.v("strike_kick") * 0.6)
	var at := pos + dir * 50.0 + Vector2(0, -SliceBullet.GUN_H)
	it._glow.star(at, dir, Color(0.7, 1.4, 1.5), 0.1)
	it._glow.burst(at, dir, 14, 700.0, Color(1.6, 2.8, 3.0))

# --- drawn layers --------------------------------------------------------------

## A bullet hole on a face turned to the camera.
class Hole extends Node2D:
	func _draw() -> void:
		var up := Vector2(0, -SliceBullet.GUN_H - 2.0)
		draw_circle(up, 8.0, Color(0, 0, 0, 0.28))
		draw_circle(up, 4.0, Color(0.01, 0.01, 0.02, 0.9))
		draw_arc(up, 4.5, PI * 0.1, PI * 0.9, 8, Color(0.75, 0.72, 0.68, 0.5), 1.5)

## Casings and chips lying still. Only redrawn when something lands.
class Litter extends Node2D:
	var bits: Array[Dictionary] = []

	func drop(bit: Dictionary) -> void:
		bits.append(bit)
		if bits.size() > MAX_LITTER:
			bits.pop_front()
		queue_redraw()

	func _draw() -> void:
		for b in bits:
			draw_set_transform(b.pos, b.rot, Vector2.ONE)
			draw_rect(Rect2(-b.size / 2.0, b.size), b.color)

## Casings and chips tumbling: `pos` is on the floor, `h` is height above it.
class Loose extends Node2D:
	signal landed(bit: Dictionary)
	var bits: Array[Dictionary] = []

	func toss(pos: Vector2, vel: Vector2, h: float, up: float, size: Vector2, color: Color, id: String) -> void:
		bits.append({"pos": pos, "vel": vel, "h": h, "up": up, "size": size, "color": color,
			"id": id, "rot": randf() * TAU, "spin": randf_range(-18, 18), "hops": 0})

	func _process(delta: float) -> void:
		if bits.is_empty():
			return
		var flying: Array[Dictionary] = []
		for b in bits:
			b.up -= 1100.0 * delta
			b.h += b.up * delta
			b.pos += b.vel * delta
			b.rot += b.spin * delta
			if b.h <= 0.0:
				b.h = 0.0
				b.hops += 1
				b.up *= -0.35
				b.vel *= 0.45
				if b.hops == 1 and b.id != "":
					SliceFx.sound(b.id, b.pos, -8.0)
				if b.hops >= 3:
					landed.emit(b)
					continue
			flying.append(b)
		bits = flying
		queue_redraw()

	func _draw() -> void:
		for b in bits:
			draw_set_transform(b.pos - Vector2(0, b.h), b.rot, Vector2.ONE)
			draw_rect(Rect2(-b.size / 2.0, b.size), b.color)

## Soft puffs that grow and fade. `radius` is its start and end size.
class Puffs extends Node2D:
	var dot: Texture2D
	var bits: Array[Dictionary] = []

	func puff(pos: Vector2, vel: Vector2, life: float, radius: Vector2, color: Color) -> void:
		bits.append({"pos": pos, "vel": vel, "life": life, "t": 0.0, "radius": radius, "color": color})

	func _process(delta: float) -> void:
		if bits.is_empty():
			return
		for b in bits:
			b.t += delta
			b.pos += b.vel * delta
			b.vel *= exp(-3.0 * delta)
		bits = bits.filter(func(b: Dictionary) -> bool: return b.t < b.life)
		queue_redraw()

	func _draw() -> void:
		for b in bits:
			var k: float = b.t / b.life
			var r := lerpf(b.radius.x, b.radius.y, sqrt(k))
			draw_texture_rect(dot, Rect2(b.pos - Vector2(r, r), Vector2(r, r) * 2.0), false,
				Color(b.color, b.color.a * (1.0 - k)))

## Everything that shines: sparks, muzzle stars, strike arcs.
class Sparks extends Node2D:
	const ARC_TIME := 0.13
	var dot: Texture2D
	var bits: Array[Dictionary] = []

	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m

	func burst(pos: Vector2, dir: Vector2, n: int, speed: float, color: Color) -> void:
		for i in n:
			bits.append({"kind": "spark", "pos": pos, "t": 0.0, "life": randf_range(0.1, 0.28), "color": color,
				"vel": dir.rotated(randf_range(-0.9, 0.9)) * speed * randf_range(0.3, 1.0)})

	func star(pos: Vector2, dir: Vector2, color: Color, life: float) -> void:
		bits.append({"kind": "star", "pos": pos, "vel": Vector2.ZERO, "dir": dir, "t": 0.0, "life": life,
			"color": color, "size": randf_range(0.85, 1.2)})

	func arc(pos: Vector2, dir: Vector2) -> void:
		bits.append({"kind": "arc", "pos": pos, "vel": Vector2.ZERO, "dir": dir, "t": 0.0, "life": ARC_TIME,
			"color": Color(0.9, 1.0, 1.1)})

	func crescent(pos: Vector2, dir: Vector2, way: int, reach: float, arc: float) -> void:
		bits.append({"kind": "crescent", "pos": pos, "vel": Vector2.ZERO, "dir": dir, "t": 0.0, "life": 0.17,
			"way": way, "reach": reach, "arc": arc, "color": Color(0.75, 1.5, 1.6)})

	func line(pos: Vector2, dir: Vector2) -> void:
		bits.append({"kind": "line", "pos": pos, "vel": Vector2.ZERO, "dir": dir, "t": 0.0, "life": 0.16,
			"color": Color(2.4, 3.2, 3.4)})

	func _process(delta: float) -> void:
		if bits.is_empty():
			return
		for b in bits:
			b.t += delta
			b.pos += b.vel * delta
			if b.kind == "spark":
				b.vel += Vector2(0, 900) * delta
		bits = bits.filter(func(b: Dictionary) -> bool: return b.t < b.life)
		queue_redraw()

	func _draw() -> void:
		for b in bits:
			var k: float = 1.0 - b.t / b.life
			match b.kind:
				"spark":
					draw_line(b.pos, b.pos - b.vel * 0.03, Color(b.color, k), 2.5)
				"star":
					var side: Vector2 = b.dir.orthogonal()
					var s: float = b.size
					draw_texture_rect(dot, Rect2(b.pos - Vector2(80, 80) * s, Vector2(160, 160) * s), false, Color(b.color, 0.7))
					draw_colored_polygon(PackedVector2Array([b.pos - b.dir * 12.0, b.pos + side * 13.0 * s,
						b.pos + b.dir * 78.0 * s, b.pos - side * 13.0 * s]), Color(1.0, 0.95, 0.8))
					draw_colored_polygon(PackedVector2Array([b.pos + side * 38.0 * s, b.pos + b.dir * 18.0,
						b.pos - side * 38.0 * s, b.pos - b.dir * 6.0]), Color(1.0, 0.8, 0.5, 0.8))
				"arc":
					# squashed to the floor's 3/4 view, sweeping across `dir`
					draw_set_transform(b.pos, 0.0, Vector2(1.0, 0.7))
					var a: float = (b.dir / Vector2(1.0, 0.7)).angle()
					var head := a + lerpf(1.0, 0.1, k)
					draw_arc(Vector2.ZERO, 96.0, head - 1.3, head, 14, Color(b.color, 0.75 * k), 16.0 * k + 2.0)
					draw_set_transform(Vector2.ZERO)
				"crescent":
					# the blade is across in the first third, then its trail thins out
					draw_set_transform(b.pos, 0.0, Vector2(1.0, 0.7))
					var mid: float = (b.dir / Vector2(1.0, 0.7)).angle()
					var across := minf(1.0, (1.0 - k) * 3.0 + 0.35)
					var from: float = mid - b.way * b.arc
					var to: float = from + b.way * 2.0 * b.arc * across
					var outer := PackedVector2Array()
					var inner := PackedVector2Array()
					for i in 17:
						var f := i / 16.0
						var ray := Vector2.from_angle(lerpf(from, to, f))
						outer.append(ray * b.reach)
						inner.append(ray * (b.reach - 74.0 * k * f * sqrt(1.0 - f * f * 0.98)))
					inner.reverse()
					draw_polyline(outer, Color(b.color, 0.9 * k), 5.0 * k + 1.0)
					for i in 16:              # quads, as the whole ring can't be triangulated once it's thin
						draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[15 - i], inner[16 - i]]),
							PackedColorArray([Color(b.color, 0.7 * k * i / 16.0), Color(b.color, 0.7 * k * (i + 1) / 16.0),
								Color(b.color, 0.0), Color(b.color, 0.0)]), PackedVector2Array())
					draw_set_transform(Vector2.ZERO)
				"line":
					var half: Vector2 = b.dir * lerpf(150.0, 90.0, k)
					var thick: Vector2 = b.dir.orthogonal() * 7.0 * k
					draw_colored_polygon(PackedVector2Array([b.pos - half, b.pos + thick, b.pos + half, b.pos - thick]), b.color)
