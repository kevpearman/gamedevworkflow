class_name GbFloor
extends RefCounted

## Freight Receiving floor, greybox blockout (docs/FREIGHT-FLOOR-DESIGN.md).
##
## Placeholder squares and rectangles only: every prop is a labelled box so
## the layouts can be walked and judged before the Tripo models exist.
## Scale: 1 m = 105 px; one screen (1920x1080) is about 18 x 10 m.
##
## Each room has a world `origin` and a `size` in pixels. Everything inside a
## room is room-local. Rooms that share a wall are joined by `LINKS`, given in
## world coordinates along that wall, so both sides cut the same gap.
##
## Block kinds:
##   solid   blocks walking and bullets (crates, racking, pillars, forklift)
##   glass   as solid, drawn see-through (office and booth glass)
##   fence   as solid, drawn as mesh (cages, fences, gates)
##   low     blocks walking and bullets, dash skims over (desks, chairs, turnstile)
##   conv    conveyor: low for now, a moving floor later
##   pit     hole in the floor: walk in and fall, dash across
##   upper   upper level (catwalk, cabin): drawn over the top, not walkable yet
##   mark    floor paint or a zone, no collision
## Point kinds (wall- or desk-mounted, drawn as small icons):
##   terminal (hack: true = hacking it opens the room), panel, alarm, reader,
##   camera, note
## Workers are non-combat staff (Kev's dock worker model) walking a loop of
## work spots, with an optional "move" clip (walk or carry) and "work" clip
## played at each spot. They run for the nearest alarm panel when they see
## the runner or hear a shot.

const M := 105.0           # pixels per metre

const SMALL := Vector2(2880, 1620)      # 1.5 x 1.5 screens
const STANDARD := Vector2(3840, 2160)   # 2 x 2
const LARGE := Vector2(5760, 2160)      # 3 x 2

## Area colour bands (ZONE-1-FREIGHT.md): wayfinding paint on the back wall.
const AREA := {
	"freight": Color("e8a33d"), "security": Color("3fc6d6"),
	"staff": Color("9aa0ad"), "plant": Color("5fbf6a"),
}

## Doors between rooms. `span` is world x (north/south walls) or world y
## (east/west walls). `exit` marks the door into an exit room: closed exits
## are sealed for the run.
const LINKS := [
	{"a": "dock", "b": "scan", "span": [1200, 1440]},
	{"a": "scan", "b": "sort", "span": [1200, 1440]},
	{"a": "sort", "b": "store", "span": [1700, 1940]},
	{"a": "scan", "b": "cage", "span": [6480, 6720], "label": "MESH DOOR"},
	{"a": "scan", "b": "plift", "span": [7040, 7280], "exit": "plift"},
	{"a": "sort", "b": "stairs", "span": [10280, 10520], "exit": "stairs", "label": "FIRE DOOR"},
	{"a": "store", "b": "flift", "span": [1200, 1500], "exit": "flift"},
]

const ENTRIES := {
	"lorry": {"room": "dock", "title": "Lorry bay"},
	"vent": {"room": "scan", "title": "Vent drop"},
	"crate": {"room": "store", "title": "Inside a crate"},
}

const EXITS := {
	"flift": "Freight lift", "plift": "Personnel lift", "stairs": "Stairwell",
}

# --- helpers: keep the room tables short -------------------------------------

static func _b(k: String, x: float, y: float, w: float, h: float, t: String = "", ht: float = -1.0) -> Dictionary:
	if ht < 0.0:
		ht = {"solid": 110.0, "glass": 120.0, "fence": 130.0, "low": 45.0, "conv": 40.0}.get(k, 0.0)
	return {"k": k, "r": Rect2(x, y, w, h), "t": t, "h": ht}

static func S(x: float, y: float, w: float, h: float, t: String = "", ht: float = 110.0) -> Dictionary:
	return _b("solid", x, y, w, h, t, ht)

static func L(x: float, y: float, w: float, h: float, t: String = "") -> Dictionary:
	return _b("low", x, y, w, h, t)

static func G(x: float, y: float, w: float, h: float, t: String = "") -> Dictionary:
	return _b("glass", x, y, w, h, t)

static func F(x: float, y: float, w: float, h: float, t: String = "") -> Dictionary:
	return _b("fence", x, y, w, h, t)

static func C(x: float, y: float, w: float, h: float, t: String = "") -> Dictionary:
	return _b("conv", x, y, w, h, t)

static func P(x: float, y: float, w: float, h: float, t: String = "") -> Dictionary:
	return _b("pit", x, y, w, h, t)

static func U(x: float, y: float, w: float, h: float, t: String = "") -> Dictionary:
	return _b("upper", x, y, w, h, t)

static func Z(x: float, y: float, w: float, h: float, t: String = "", style: String = "") -> Dictionary:
	var d := _b("mark", x, y, w, h, t)
	d["style"] = style
	return d

static func pt(k: String, x: float, y: float, t: String, hack: bool = false) -> Dictionary:
	return {"k": k, "p": Vector2(x, y), "t": t, "hack": hack}

static func pallet(x: float, y: float, t: String = "PALLET") -> Dictionary:
	return S(x, y, 126, 105, t, 130.0)

static func pillar(x: float, y: float) -> Dictionary:
	return S(x, y, 63, 63, "", 260.0)

static func rack(x: float, y0: float, y1: float, t: String = "RACKING") -> Dictionary:
	return S(x, y0, 230, y1 - y0, t, 300.0)

static func cameras(w: float, h: float) -> Array:
	return [pt("camera", 130, 270, "CAM"), pt("camera", w - 130, 270, "CAM"),
		pt("camera", 130, h - 110, "CAM"), pt("camera", w - 130, h - 110, "CAM")]

# --- the rooms -----------------------------------------------------------------

static func rooms() -> Dictionary:
	return {
		"dock": _dock(), "scan": _scan(), "sort": _sort(), "store": _store(),
		"cage": _cage(), "plift": _plift(), "stairs": _stairs(), "flift": _flift(),
	}

static func _dock() -> Dictionary:
	var W := STANDARD.x
	var H := STANDARD.y
	return {
		"title": "Loading Bay", "status": "DECIDED", "size_name": "Standard 2x2",
		"origin": Vector2(0, 0), "size": STANDARD, "area": "freight", "kind": "entry",
		"sign": "LOADING BAY 03",
		"wall_doors": [
			{"side": "west", "a": 780, "b": 1140, "t": "DOCK DOOR 1: LORRY BACKED IN", "style": "lorry"},
			{"side": "west", "a": 1500, "b": 1860, "t": "DOCK DOOR 2 (shut, warning light flashing)", "style": "shut"},
		],
		"entries": {"lorry": Vector2(250, 960)},
		"blocks": [
			Z(60, 790, 320, 340, "LEVELLER 1 (lorry ramp)", "plate"),
			P(60, 1520, 240, 320, "LIFTED LEVELLER\n(pit: dash over)"),
			Z(380, 1200, W - 440, 240, "FORKLIFT LANE  >>>", "lane"),
			Z(500, 250, 400, 270, "BAY A", "bay"), Z(950, 250, 400, 270, "BAY B", "bay"),
			Z(1400, 250, 400, 270, "BAY C", "bay"), Z(1850, 250, 400, 270, "BAY D", "bay"),
			pallet(530, 290, "WRAPPED\nPALLET"), pallet(700, 290, "WRAPPED\nPALLET"),
			pallet(980, 290, "WRAPPED\nPALLET"), pallet(1150, 290, "WRAPPED\nPALLET"),
			pallet(1880, 290, "WRAPPED\nPALLET"), pallet(2060, 360, "WRAPPED\nPALLET"),
			_b("low", 2350, 300, 126, 105, "EMPTY\nPALLETS", 60.0),
			pallet(420, 830), pallet(420, 1000),
			L(600, 880, 60, 150, "JACK"),
			# Glass-fronted dock office, NE corner: desk faces the window over the dock.
			G(2800, 230, 30, 670, ""), G(2800, 880, 700, 30, "OFFICE GLASS"), G(3640, 880, 140, 30, ""),
			Z(2830, 230, 950, 650, "DOCK OFFICE", "room"),
			L(2860, 450, 84, 168, "DESK"), L(2970, 505, 60, 60, "CHAIR"),
			S(3640, 240, 120, 60, "FILING", 140.0), S(3300, 240, 80, 60, "COFFEE", 120.0),
			# Forklift parked at its charger on the south wall.
			S(1790, 1840, 126, 240, "FORKLIFT\n(charging)", 150.0),
			pillar(1300, 880), pillar(2500, 880), pillar(1300, 1700), pillar(2500, 1700), pillar(3300, 1700),
		],
		"points": [
			pt("panel", 95, 740, "DOOR 1 PANEL"), pt("panel", 95, 1460, "DOOR 2 PANEL"),
			pt("terminal", 2900, 530, "DOOR CRT"),
			pt("note", 3060, 420, "cold coffee"),
			pt("panel", 1853, 2085, "CHARGER"),
			pt("alarm", 2600, 245, "ALARM"),
		] + cameras(W, H),
		"workers": [
			{"t": "DOCK HAND", "move": "carry", "work": "rummage", "spots": [Vector2(570, 960), Vector2(1060, 620)]},
			{"t": "DOCK HAND", "move": "carry", "work": "rummage", "spots": [Vector2(570, 1110), Vector2(1600, 620), Vector2(2300, 620)]},
			{"t": "FORKLIFT DRIVER", "work": "smoke", "spots": [Vector2(900, 1320), Vector2(3500, 1320)]},
			{"t": "CLERK", "work": "tablet", "spots": [Vector2(3010, 600), Vector2(3560, 360)]},
		],
	}

static func _scan() -> Dictionary:
	var W := STANDARD.x
	var H := STANDARD.y
	return {
		"title": "Goods-In Scanning", "status": "DECIDED", "size_name": "Standard 2x2",
		"origin": Vector2(3840, 0), "size": STANDARD, "area": "security", "kind": "combat",
		"sign": "GOODS-IN SCANNING",
		"wall_doors": [
			{"side": "south", "a": 560, "b": 720, "t": "VENT", "style": "vent"},
		],
		"entries": {"vent": Vector2(640, 1960)},
		"blocks": [
			# Freight lane (north): conveyor through the X-ray tunnel, out east.
			Z(80, 560, 420, 300, "IN-FEED", "bay"),
			C(380, 640, 1320, 120, "CONVEYOR  >>>"), C(2200, 640, 1580, 120, "CONVEYOR  >>>"),
			S(1700, 590, 500, 220, "X-RAY TUNNEL\n(crawl through = alarm\nunless hacked)", 150.0),
			C(2920, 230, 120, 410, "DIVERTER"),
			# Guard booth (centre): raised, armoured glass both sides.
			Z(1530, 1030, 840, 440, "RAISED BOOTH", "room"),
			G(1500, 1000, 900, 30, "ARMOURED GLASS"), G(1500, 1470, 900, 30, "ARMOURED GLASS"),
			S(1500, 1030, 30, 440, "", 150.0),
			S(2370, 1030, 30, 150, "", 150.0), S(2370, 1320, 30, 150, "", 150.0),
			L(1650, 1050, 600, 84, "DESK (faces X-ray screens)"), L(1920, 1160, 60, 60, "CHAIR"),
			# Staff lane (south): scanner arch, turnstile, badge reader.
			Z(380, 1700, W - 440, 300, "STAFF LANE  >>>", "lane"),
			F(2000, 1500, 30, 290, ""), F(2000, 1910, 30, 190, "FENCE"),
			L(2000, 1790, 30, 120, "TURNSTILE"),
			S(1820, 1760, 30, 30, "", 230.0), S(1820, 1910, 30, 30, "", 230.0),
			Z(1800, 1790, 70, 120, "ARCH", "plate"),
			pillar(900, 1150), pillar(3100, 1150),
		],
		"points": [
			pt("terminal", 1660, 1300, "CRT BANK: SECURITY HUB\n(cameras off + map)", true),
			pt("terminal", 2560, 1250, "CABLE JUNCTION\n(slow hack)", true),
			pt("note", 1960, 1090, "X-ray frozen on odd crate"),
			pt("note", 1720, 1100, "magazine"),
			pt("reader", 2070, 1775, "BADGE"),
			pt("alarm", 1000, 245, "ALARM"),
		] + cameras(W, H),
		"enemies": [Vector2(1200, 900), Vector2(2800, 1350), Vector2(2400, 1850)],
		"workers": [
			{"t": "SCANNER OPERATOR", "work": "tablet", "spots": [Vector2(1960, 1300), Vector2(1640, 1380)]},
			{"t": "WORKER + PALLET JACK", "move": "carry", "work": "wipe", "spots": [Vector2(500, 900), Vector2(1600, 900), Vector2(2700, 900), Vector2(3600, 940)]},
		],
	}

static func _sort() -> Dictionary:
	var W := LARGE.x
	var H := LARGE.y
	var b := [
		C(60, 640, 840, 120, "FEED  >>>"), C(900, 640, 120, 920, "SPLIT"),
		C(1020, 640, 3680, 120, "LINE A: LABS  >>>"),
		C(1020, 1040, 3680, 120, "LINE B: EXEC  >>>"),
		C(1020, 1440, 3680, 120, "LINE C: FOOD COURT  >>>"),
		S(3000, 900, 260, 130, "JAM: CARTON PILE", 90.0),
		Z(3280, 900, 160, 100, "split carton", "plate"),
	]
	# Chutes drop into roll cages along each line.
	var lines := [[760.0, "LABS"], [1160.0, "EXEC"], [1560.0, "FOOD"]]
	for ln in lines:
		for x in [1500.0, 2300.0, 3700.0]:
			b.append(S(x, ln[0] + 20.0, 84, 74, "CAGE\n" + ln[1], 140.0))
	b += [
		L(4780, 620, 200, 160, "PACKING\nSTATION"),
		L(4780, 1020, 200, 160, "PACKING\nSTATION"),
		L(4780, 1420, 200, 160, "PACKING\nSTATION"),
		Z(60, 1580, W - 120, 120, "WALKWAY", "lane"),
		pillar(1300, 1820), pillar(2500, 1820), pillar(3700, 1820), pillar(4900, 1820),
		pillar(1800, 470), pillar(4500, 470),
		# Upper level: catwalk along the north wall and across the lines.
		U(60, 240, W - 120, 200, "CATWALK (upper level, not walkable yet)"),
		U(2800, 440, 200, 1160, "CATWALK"),
		U(3400, 240, 800, 400, "LINE-CONTROL CABIN\n(desk faces window, CRT)"),
		Z(200, 440, 200, 320, "STAIRS UP", "stairs"),
		Z(5500, 440, 60, 140, "LADDER", "stairs"),
	]
	return {
		"title": "Sorting Hall", "status": "DECIDED", "size_name": "Large 3x2",
		"origin": Vector2(7680, 0), "size": LARGE, "area": "freight", "kind": "combat",
		"sign": "SORTING HALL",
		"blocks": b,
		"points": [
			pt("terminal", 300, 800, "LINE CONTROL\n(cabin CRT, used from\nbelow for now)", true),
			pt("note", 3350, 880, "amber beacon spinning"),
			pt("alarm", 5000, 245, "ALARM"),
		] + cameras(W, H),
		"enemies": [Vector2(2000, 900), Vector2(3500, 1300), Vector2(4300, 1850), Vector2(1500, 1850)],
		"workers": [
			{"t": "PICKER", "work": "rummage", "spots": [Vector2(5070, 700), Vector2(5070, 1100)]},
			{"t": "PICKER", "move": "carry", "work": "rummage", "spots": [Vector2(5070, 1500), Vector2(5070, 1250)]},
			{"t": "PICKER", "move": "carry", "work": "wipe", "spots": [Vector2(1500, 1720), Vector2(3500, 1720)]},
			{"t": "SUPERVISOR", "work": "tablet", "spots": [Vector2(3600, 520), Vector2(4300, 520)]},
		],
	}

static func _store() -> Dictionary:
	var W := STANDARD.x
	var H := STANDARD.y
	return {
		"title": "Storage", "status": "PROPOSED", "size_name": "Standard 2x2",
		"origin": Vector2(13440, 0), "size": STANDARD, "area": "freight", "kind": "combat",
		"sign": "STORAGE",
		"wall_doors": [
			{"side": "north", "a": 1200, "b": 1560, "t": "SEALED ROLLER DOOR: QUARANTINE CAGE", "style": "shut"},
			{"side": "south", "a": 3000, "b": 3240, "t": "FIRE DOOR (push bar)", "style": "fire"},
		],
		"entries": {"crate": Vector2(1480, 1330)},
		"blocks": [
			rack(500, 520, 1600, "RACKING\n(full)"),
			rack(1045, 520, 1000, "RACKING"), _b("low", 1045, 1000, 230, 200, "HALF-EMPTY", 45.0),
			rack(1045, 1200, 1600, "RACKING"),
			rack(1590, 520, 880, "RACKING"), rack(1590, 1140, 1600, "RACKING"),
			S(1590, 900, 775, 220, "COLLAPSED RACK + SPILLED BOXES", 120.0),
			rack(2135, 520, 880, "DAMAGED RACK\n(shoot to topple,\nlater)"), rack(2135, 1140, 1600, "RACKING"),
			rack(2680, 520, 1600, "RACKING\n(full)"),
			Z(540, 1610, 150, 40, "A1", "plate"), Z(1085, 1610, 150, 40, "A2", "plate"),
			Z(1630, 1610, 150, 40, "A3", "plate"), Z(2175, 1610, 150, 40, "A4", "plate"),
			Z(2720, 1610, 150, 40, "A5", "plate"),
			Z(60, 1680, W - 120, 420, "FORKLIFT AISLE  >>>", "lane"),
			L(1350, 1655, 100, 60, "STAND"),
			L(1300, 1220, 126, 105, "OPEN\nCRATE"),
			# Mesh-fenced high-value bay, NE corner.
			F(3100, 230, 30, 680, ""), F(3100, 880, 250, 30, "MESH"), F(3530, 880, 250, 30, "MESH"),
			_b("fence", 3350, 880, 180, 30, "PADLOCKED GATE", 130.0),
			S(3300, 400, 125, 118, "HIGH-VALUE"), S(3560, 560, 125, 118, "HIGH-VALUE"),
		],
		"points": [
			pt("reader", 1630, 250, "CARD"),
			pt("panel", 2010, 245, "JUNCTION BOX"),
			pt("terminal", 1880, 290, "DOOR TERMINAL (hack)", true),
			pt("terminal", 1400, 1660, "STOCK CRT"),
			pt("note", 1300, 1760, "stock printout taped on"),
			pt("alarm", 800, 245, "ALARM"),
		] + cameras(W, H),
		"enemies": [Vector2(1975, 700), Vector2(890, 1300), Vector2(3300, 1350)],
		"workers": [
			{"t": "STOCK CHECKER", "work": "tablet", "spots": [Vector2(400, 1730), Vector2(2950, 1730)]},
			{"t": "FORKLIFT DRIVER", "work": "smoke", "spots": [Vector2(600, 1990), Vector2(3500, 1990)]},
		],
	}

static func _cage() -> Dictionary:
	var W := SMALL.x
	var H := SMALL.y
	return {
		"title": "Quarantine Cage", "status": "NAMED ONLY (layout is a first guess)", "size_name": "Small 1.5x1.5",
		"origin": Vector2(4320, -1620), "size": SMALL, "area": "security", "kind": "side",
		"sign": "QUARANTINE",
		"blocks": [
			C(2420, 1000, 120, 560, "DIVERTER IN"),
			F(400, 230, 30, 640, ""), F(1100, 230, 30, 640, ""), F(1800, 230, 30, 640, ""),
			F(430, 840, 450, 30, "PEN 1"), F(1130, 840, 450, 30, "PEN 2"), F(1830, 840, 450, 30, "PEN 3"),
			S(520, 400, 125, 118, "FLAGGED\nCRATE"), S(720, 560, 125, 118, "FLAGGED\nCRATE"),
			S(1250, 420, 125, 118, "FLAGGED\nCRATE"), S(1950, 380, 125, 118, "FLAGGED\nCRATE"),
			L(1100, 1150, 320, 120, "INSPECTION TABLE\n(opened crate)"),
		],
		"points": [pt("terminal", 2600, 300, "QUARANTINE LOG"), pt("alarm", 200, 245, "ALARM")],
	}

static func _plift() -> Dictionary:
	return {
		"title": "Personnel lift (exit)", "status": "AGREED IDEA", "size_name": "Small 1.5x1.5",
		"origin": Vector2(4800, 2160), "size": SMALL, "area": "staff", "kind": "exit",
		"sign": "STAFF LIFTS",
		"exit": {"id": "plift", "zone": Rect2(850, 1300, 1000, 260), "needs": "staff ID from a guard, or hack the call panel"},
		"wall_doors": [
			{"side": "south", "a": 900, "b": 1200, "t": "LIFT A", "style": "lift"},
			{"side": "south", "a": 1500, "b": 1800, "t": "LIFT B", "style": "lift"},
		],
		"blocks": [
			L(300, 600, 300, 80, "BENCH"), L(300, 900, 300, 80, "BENCH"),
			S(2700, 300, 60, 60, "PLANT", 150.0),
		],
		"points": [pt("terminal", 1350, 1540, "CALL PANEL"), pt("alarm", 2400, 245, "ALARM")],
	}

static func _stairs() -> Dictionary:
	return {
		"title": "Stairwell (exit)", "status": "AGREED IDEA", "size_name": "Small 1.5x1.5",
		"origin": Vector2(9000, 2160), "size": SMALL, "area": "staff", "kind": "exit",
		"sign": "STAIRS B", "alarm_on_enter": "Stairwell fire door opened",
		"exit": {"id": "stairs", "zone": Rect2(1950, 350, 700, 250), "needs": "no key, but the fire door alarms"},
		"blocks": [
			Z(1900, 350, 800, 1150, "STAIRS UP", "stairs"),
			L(1860, 350, 30, 950, ""),
			S(400, 1300, 60, 60, "MOP", 80.0),
		],
		"points": [pt("note", 1400, 500, "fire door alarm sounds on entry")],
	}

static func _flift() -> Dictionary:
	return {
		"title": "Freight lift (exit)", "status": "AGREED IDEA", "size_name": "Small 1.5x1.5",
		"origin": Vector2(17280, 270), "size": SMALL, "area": "freight", "kind": "exit",
		"sign": "FREIGHT LIFT",
		"exit": {"id": "flift", "zone": Rect2(1000, 350, 1500, 1100), "needs": "hack the manifest or a keycard; hold the platform as it rises"},
		"blocks": [
			Z(1000, 350, 1500, 1100, "FREIGHT LIFT PLATFORM", "hazard"),
			pallet(1600, 800),
		],
		"points": [pt("terminal", 850, 700, "LIFT CONTROL"), pt("alarm", 500, 245, "ALARM")],
	}
