class_name Door
extends Area2D

## A depth transition. The player turns, walks into the screen, and the scene
## cuts. Deliberately not a movement axis — depth is punctuation.

@export var target_room := ""
@export var target_spawn := ""
@export var label := "Door"
@export var locked := false
@export var locked_message := "It won't budge."

func prompt() -> String:
	return "%s   [E]" % label
