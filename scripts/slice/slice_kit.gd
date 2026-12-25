class_name SliceKit
extends RefCounted

## The bodies you can play, switched while playing with one key (SliceInput
## "body") so they can be compared by hand. Each has its own sheets, its own
## blows on the strike button and its own sidearm. The rules behind the numbers
## are in docs/STREET-SAMURAI.md. Distances are 1080p pixels, times are seconds.
##
## A blow:
##   clip     six baked frames: two winding up, contact, swing, follow, recover
##   windup   from the press to contact, once in reach
##   time     how long it lasts. A dash cancels it at any point
##   gap      from the press to when the next blow, or walking off, may cut it short
##   reach    feet to feet; arc is radians either side of the blow
##   throw    how far it throws, as a share of SliceFeel's strike_throw
##   freeze   how long it stops the game, as a share of strike_freeze
##   sweep    which way the blade's streak travels: 1 or -1; 0 is a blunt blow

const BODIES: Array[Dictionary] = [
	{
		"name": "WORK-FRAME",
		"sheet": "res://art/characters/player_topdown/",
		"fall": "res://art/characters/player_fall_topdown/",
		"bake": "res://bake/sprite/player_topdown.json",
		"fall_bake": "res://bake/sprite/player_fall_topdown.json",
		"aim_bones": ["RightHand", "LeftHand"],         # the live model points this line at the target
		"scale": 0.75,                 # baked at 1440p scale, drawn ~190 px tall
		"rates": {},
		"blows": [
			{"clip": "strike", "swing": "swing", "land": "strike", "damage": 2, "windup": 0.06, "time": 0.3,
				"gap": 0.36, "reach": 125.0, "arc": PI / 3.0, "throw": 1.0, "freeze": 1.0, "sweep": 0},
		],
		"faces_aim": true,             # a gun body: always turned to the aim, gun up, legs running any way
		"rounds": 0,                   # 0: the gun never runs dry
		"parry": 0.0,
	},
	{
		"name": "SAMURAI",
		"sheet": "res://art/characters/samurai_topdown/",
		"fall": "res://art/characters/samurai_fall_topdown/",
		"bake": "res://bake/sprite/samurai_topdown.json",
		"fall_bake": "res://bake/sprite/samurai_fall_topdown.json",
		"aim_bones": ["LeftUpperArm", "LeftHand"],
		"scale": 1.0,                  # baked at 1080p scale: the sword needs wide frames
		"rates": {"idle": [2.0, 0.0], "run": [13.3, 439.0], "strafer": [13.3, 336.0], "strafel": [13.3, 228.0]},
		"blows": [
			{"clip": "strike", "swing": "slash", "land": "cut", "damage": 2, "windup": 0.05, "time": 0.34,
				"gap": 0.24, "reach": 165.0, "arc": 1.25, "throw": 0.25, "freeze": 0.8, "sweep": -1},
			{"clip": "strike2", "swing": "slash", "land": "cut", "damage": 2, "windup": 0.05, "time": 0.34,
				"gap": 0.24, "reach": 165.0, "arc": 1.25, "throw": 0.25, "freeze": 0.8, "sweep": 1},
			{"clip": "strike3", "swing": "slash", "land": "cut", "damage": 4, "windup": 0.09, "time": 0.46,
				"gap": 0.38, "reach": 185.0, "arc": 1.6, "throw": 1.0, "freeze": 1.0, "sweep": -1},
		],
		## Strike during a dash: it ends by cutting everyone you went through.
		"dash_blow": {"clip": "draw_cut", "swing": "slash", "land": "cut", "damage": 4, "windup": 0.03, "time": 0.4,
			"gap": 0.45, "reach": 165.0, "arc": 1.25, "throw": 0.25, "freeze": 1.0, "sweep": -1},
		"faces_aim": false,            # turns to where he's going, and to the aim to act
		"rounds": 6,
		"kill_loads": 3,               # rounds a kill with the sword puts back
		"parry": 0.25,                 # after a press, shots from the front go back
	},
]
const CHAIN := 0.45                    # after a blow ends, the next in the row still follows it
const PARRY_ARC := 1.75                # radians either side of the blow
const PARRY_DAMAGE := 4                # what a returned shot does
const PARRY_SPEED := 2.4               # and how much faster it flies

## Both survive a restart (R), like SliceFeel's level.
static var current := 0
## Draw the player from the 3D model each frame, or from the baked sheets.
static var live := true

static func body() -> Dictionary:
	return BODIES[current]

static func next() -> void:
	current = (current + 1) % BODIES.size()
