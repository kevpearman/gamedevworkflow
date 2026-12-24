extends Node

## Renders the greybox floor for review. Needs a display (xvfb-run).
## Output: art/dbg_gb_*.png (gitignored): one whole-room overview per room,
## plus in-game frames at normal zoom.

var main: Node2D

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://art/dbg_gb_%s.png" % name)
	print("saved ", name)

## Whole room at 1:1 through a SubViewport that shares the game world.
func overview(r: GbRoom) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(r.size)
	sv.world_2d = get_viewport().world_2d
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	sv.transparent_bg = false
	var c := Camera2D.new()
	c.position = r.origin() + r.size / 2.0
	sv.add_child(c)
	add_child(sv)
	c.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("res://art/dbg_gb_room_%s.png" % r.id)
	print("saved room ", r.id)
	sv.queue_free()
	main.cam.make_current()

func _ready() -> void:
	main = load("res://scenes/greybox/freight_floor.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().physics_frame
	var p: SlicePlayer = main.player
	p.aim_override = Vector2(1, 0.3)
	for i in 30:
		await get_tree().physics_frame
	await shot("1_lorry_entry")
	for r: GbRoom in main.rooms.values():
		r.spawn_enemies()
	for i in 4:
		await get_tree().physics_frame
	for g in get_tree().get_nodes_in_group("enemy"):
		g.process_mode = Node.PROCESS_MODE_DISABLED
		g.modulate.a = 1.0
	for w in get_tree().get_nodes_in_group("worker"):
		w.process_mode = Node.PROCESS_MODE_DISABLED
	p.process_mode = Node.PROCESS_MODE_DISABLED
	for r: GbRoom in main.rooms.values():
		await overview(r)
	main._map.big = true
	await shot("2_map")
	get_tree().quit()
