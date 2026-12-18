extends Node2D

## Room manager. Owns the player, the camera and the fade, swaps room scenes,
## and routes interaction prompts.

const FADE := 0.32

@onready var _player: Walker = $Player
@onready var _camera: Camera2D = $Camera
@onready var _fade: ColorRect = $Fade/Rect
@onready var _prompt: Label = $HUD/Prompt
@onready var _message: Label = $HUD/Message
@onready var _title: Label = $HUD/RoomTitle

var _room: Node2D
var _room_id := ""
var _near_door: Door = null
var _near_stairs: Stairs = null
var _busy := false

func _ready() -> void:
	_fade.color.a = 0.0
	_message.text = ""
	_load_room("hall", "start")

func _process(_delta: float) -> void:
	_camera.global_position = _camera.global_position.lerp(_player.global_position + Vector2(0, -95), 0.12)
	_refresh_prompt()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
	if _busy or _player.state != Walker.State.FREE:
		return
	if event.is_action_pressed("interact") and _near_door:
		_use_door(_near_door)
	elif _near_stairs:
		if event.is_action_pressed("look_up") and _near_stairs.nearest_end(_player.global_position) == "bottom":
			_use_stairs(_near_stairs, _near_stairs.top.global_position)
		elif event.is_action_pressed("look_down") and _near_stairs.nearest_end(_player.global_position) == "top":
			_use_stairs(_near_stairs, _near_stairs.bottom.global_position)

# --- interaction ------------------------------------------------------------

func _refresh_prompt() -> void:
	if _busy:
		_prompt.text = ""
		return
	_near_door = null
	_near_stairs = null
	var best := 40.0
	for node in get_tree().get_nodes_in_group("interactable"):
		var d: float = absf(node.global_position.x - _player.global_position.x)
		var dy: float = absf(node.global_position.y - _player.global_position.y)
		if d < best and dy < 70.0:
			best = d
			if node is Door:
				_near_door = node
				_near_stairs = null
			elif node is Stairs:
				_near_stairs = node
				_near_door = null
	if _near_door:
		_prompt.text = _near_door.prompt()
	elif _near_stairs:
		var end := _near_stairs.nearest_end(_player.global_position)
		_prompt.text = "%s   [%s]" % [_near_stairs.label, "W" if end == "bottom" else "S"]
	else:
		_prompt.text = ""

func _use_stairs(stairs: Stairs, to_pos: Vector2) -> void:
	if stairs.blocked:
		_flash(stairs.blocked_message)
		return
	_busy = true
	await _player.climb(to_pos, stairs.travel_time).finished
	_busy = false

func _use_door(door: Door) -> void:
	if door.locked:
		_flash(door.locked_message)
		return
	_busy = true
	_prompt.text = ""
	await _player.enter_door(door.global_position).finished
	await _tween_fade(1.0).finished
	_load_room(door.target_room, door.target_spawn)
	await _tween_fade(0.0).finished
	_busy = false

func _tween_fade(to: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(_fade, ^"color:a", to, FADE)
	return tw

# --- rooms ------------------------------------------------------------------

func _load_room(id: String, spawn: String) -> void:
	if _room:
		_room.queue_free()
		remove_child(_room)
	var data: Dictionary = RoomsData.ROOMS[id]
	_room = (load(data["scene"]) as PackedScene).instantiate()
	add_child(_room)
	move_child(_room, 0)
	_room_id = id
	_title.text = data["title"]
	_apply_occlusion()

	var marker := _room.get_node_or_null("Spawns/%s" % spawn) as Marker2D
	var pos := marker.global_position if marker else Vector2(120, 480)

	var bounds: Rect2 = _room.bounds
	_camera.limit_left = int(bounds.position.x)
	_camera.limit_top = int(bounds.position.y)
	_camera.limit_right = int(bounds.end.x)
	_camera.limit_bottom = int(bounds.end.y)

	if _fade.color.a > 0.5:
		_player.exit_door(pos)
	else:
		_player.global_position = pos
		_player.scale = Vector2.ONE
		_player.face_away(false)
		_player.state = Walker.State.FREE
	_camera.global_position = pos + Vector2(0, -95)

## A plated room occludes the character with its depth plate. The material goes
## on the player's Body; the polygons under it opt in via use_parent_material,
## so each is tested per-fragment against the plate.
func _apply_occlusion() -> void:
	var body := _player.get_node_or_null(^"Body") as Node2D
	if body == null:
		return
	var mat: ShaderMaterial = null
	if _room is Room:
		mat = (_room as Room).occlusion_material()
	body.material = mat
	for child in body.find_children("*", "CanvasItem", true, false):
		(child as CanvasItem).use_parent_material = mat != null

func _flash(text: String) -> void:
	_message.text = text
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void: _message.text = "")
