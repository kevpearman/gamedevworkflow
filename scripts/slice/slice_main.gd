extends Node2D

## Entry point for the roguelite core slice (step 1: movement).
## Fixed camera per room, Zelda-style: one room is one screen.

var room: SliceRoom
var player: SlicePlayer
var _hud: Label

func _ready() -> void:
	SliceInput.ensure()
	room = SliceRoom.new()
	add_child(room)
	player = SlicePlayer.new()
	player.position = room.data.spawn
	add_child(player)
	var cam := Camera2D.new()
	cam.position = SliceRoom.SIZE / 2.0
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(80, 1026)
	_hud.add_theme_font_size_override("font_size", 24)
	_hud.add_theme_color_override("font_color", Color("e8a33d"))
	layer.add_child(_hud)

func _process(_delta: float) -> void:
	_hud.text = "%s   WASD move · mouse aim · Space/Shift/RMB dash   falls: %d%s" % [
		room.data.title, player.falls, "" if player.can_dash() else "   (dash)"]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
