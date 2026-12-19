class_name Pit
extends Node2D

## A hole in the floor. Walk in and you fall (respawn at the last safe spot);
## dash across and you clear it. Pure data: the player does the point test.

var rect := Rect2()

func _init(r: Rect2 = Rect2()) -> void:
	rect = r

func _ready() -> void:
	add_to_group("pit")
