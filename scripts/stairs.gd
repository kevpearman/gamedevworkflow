class_name Stairs
extends Area2D

## Semi-automatic, RE style. Stand at one end, press up or down, and the
## player walks the flight. With no jump, stairs are the only vertical verb.

@export var blocked := false
@export var blocked_message := "Debris blocks the stairway."
@export var label := "Stairs"
@export var travel_time := 1.0

@onready var bottom: Marker2D = $Bottom
@onready var top: Marker2D = $Top

func nearest_end(pos: Vector2) -> String:
	return "bottom" if pos.distance_to(bottom.global_position) < pos.distance_to(top.global_position) else "top"
