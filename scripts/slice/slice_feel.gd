class_name SliceFeel
extends RefCounted

## How heavy the game feels: four presets, switched while playing with one key
## (SliceInput "feel") so they can be compared by hand. "today" is the weight
## the slice had before 24 Dec, silent. The bug fixes apply to all of them.
##
## The rule: the world reacts, the controls don't slow down. Nothing here adds
## a delay between a press and the action.
## Distances are 1080p pixels (1 m is about 105), times are seconds.

const PRESETS: Array[Dictionary] = [
	{
		"name": "TODAY",
		"sound": 0.0, "pitch": 1.0, "marks": 0.0, "corpses": 0.0,
		"flash": 0.0, "recoil": 0.0, "shot_kick": 0.0, "fire_move": 1.0, "shot_speed": 1500.0,
		"knock": 260.0, "stagger": 0.0, "kill_freeze": 0.0, "kill_throw": 0.0,
		"speed": 560.0, "accel": 4200.0, "friction": 5200.0,
		"dust": 0.0, "lean": 0.0, "dash_drop": 0.0, "squash": 0.0,
		"strike_freeze": 0.0, "strike_kick": 0.0, "strike_throw": 260.0, "strike_stagger": 0.0,
		"slam_damage": 0, "hurt_kick": 0.0, "hurt_freeze": 0.0,
	},
	{
		"name": "HEAVY",
		"sound": 1.0, "pitch": 1.0, "marks": 1.0, "corpses": 1.0,
		"flash": 1.5, "recoil": 4.0, "shot_kick": 3.0, "fire_move": 0.8, "shot_speed": 2400.0,
		"knock": 450.0, "stagger": 0.12, "kill_freeze": 0.05, "kill_throw": 620.0,
		"speed": 480.0, "accel": 8000.0, "friction": 4000.0,
		"dust": 1.0, "lean": 0.04, "dash_drop": 6.0, "squash": 0.07,
		"strike_freeze": 0.08, "strike_kick": 8.0, "strike_throw": 870.0, "strike_stagger": 0.5,
		"slam_damage": 1, "hurt_kick": 7.0, "hurt_freeze": 0.04,
	},
	{
		"name": "VERY HEAVY",
		"sound": 1.0, "pitch": 0.88, "marks": 1.0, "corpses": 1.0,
		"flash": 2.4, "recoil": 7.0, "shot_kick": 6.0, "fire_move": 0.65, "shot_speed": 3000.0,
		"knock": 620.0, "stagger": 0.2, "kill_freeze": 0.08, "kill_throw": 860.0,
		"speed": 440.0, "accel": 7300.0, "friction": 2750.0,
		"dust": 1.7, "lean": 0.065, "dash_drop": 11.0, "squash": 0.12,
		"strike_freeze": 0.12, "strike_kick": 14.0, "strike_throw": 1060.0, "strike_stagger": 0.75,
		"slam_damage": 1, "hurt_kick": 12.0, "hurt_freeze": 0.07,
	},
	{	# heavy on the world, light on the controls: full speed, no slowing to fire, no freeze on a kill
		"name": "QUICK",
		"sound": 1.0, "pitch": 1.0, "marks": 1.0, "corpses": 1.0,
		"flash": 1.5, "recoil": 5.0, "shot_kick": 3.5, "fire_move": 1.0, "shot_speed": 2600.0,
		"knock": 450.0, "stagger": 0.12, "kill_freeze": 0.0, "kill_throw": 700.0,
		"speed": 560.0, "accel": 11000.0, "friction": 9000.0,
		"dust": 1.0, "lean": 0.035, "dash_drop": 4.0, "squash": 0.05,
		"strike_freeze": 0.05, "strike_kick": 8.0, "strike_throw": 870.0, "strike_stagger": 0.5,
		"slam_damage": 1, "hurt_kick": 7.0, "hurt_freeze": 0.03,
	},
]

## Survives a restart (R), so a comparison isn't reset by dying.
static var level := 3
## Player comfort, 0 to 1. For the settings screen's sliders once there is one.
static var shake_amount := 1.0
static var flash_amount := 1.0

static func v(key: String) -> float:
	return PRESETS[level][key]

static func title() -> String:
	return PRESETS[level]["name"]

static func next() -> void:
	level = (level + 1) % PRESETS.size()
